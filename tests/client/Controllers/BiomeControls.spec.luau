--!strict
-- Tests for BiomeControls: what the biomes panel, the barriers and the Legendary banner read and
-- ask for (decisions D78 and D81).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Longer than a request waits for its answer, in seconds.
local TOO_LONG = 9

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Set by a test whose fake server holds its answer; afterEach lets it go.
local released = true

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	released = true
end)

afterEach(function()
	released = true
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

-- The codes Refused fires from now on.
local function refusals(): { string }
	local codes: { string } = {}
	ctx.BiomeControls.Refused:Connect(function(code: string)
		table.insert(codes, code)
	end)
	return codes
end

describe("BiomeControls", function()
	it("reads the open biomes and tells a refusal", function()
		local changes, codes = 0, refusals()
		ctx.BiomeControls.Changed:Connect(function()
			changes += 1
		end)
		harness.answers.BuyBiome = function()
			return Result.fail("needs_previous")
		end

		pushState({ biomes = { "Meadow", "Swamp" } })
		ctx.BiomeControls.buy("Canyon")

		expect(ctx.BiomeControls.owned()).toEqual({ "Meadow", "Swamp" })
		expect(ctx.BiomeControls.isOpen("Swamp")).toBe(true)
		expect(ctx.BiomeControls.isOpen("Canyon")).toBe(false)
		expect(changes).toBe(1)
		expect(codes).toEqual({ "needs_previous" })
		expect(harness.sent[1].name).toBe("BuyBiome")
		expect(harness.sent[1].args).toEqual({ name = "Canyon" })
	end)

	it("ignores a biomes state that is not a list of biomes", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		pushState({ biomes = { "Meadow", "Swamp" } })

		pushState({ biomes = "Canyon" })
		pushState({ biomes = { "Meadow", 7 } })

		expect(ctx.BiomeControls.owned()).toEqual({ "Meadow", "Swamp" })
		expect(#warn.mock.calls).toBe(2)
	end)
end)

describe("BiomeControls purchase", function()
	it("says which biome waits, sends it once and stops waiting on a refusal", function()
		released = false
		harness.answers.BuyBiome = function()
			while not released do
				task.wait()
			end
			return Result.fail("no_coins")
		end
		local seen: { string } = {}
		ctx.BiomeControls.BuyingChanged:Connect(function(biome: string?)
			table.insert(seen, biome or "none")
		end)

		ctx.BiomeControls.buy("Swamp")
		ctx.BiomeControls.buy("Swamp")
		local whileWaiting = ctx.BiomeControls.buying()
		released = true
		task.wait()
		task.wait()

		expect(whileWaiting).toBe("Swamp")
		expect(#harness.sent).toBe(1)
		expect(ctx.BiomeControls.buying()).toBeNil()
		expect(seen).toEqual({ "Swamp", "none" })
	end)

	it("waits until the server shows the biome open, and tells it was bought once", function()
		local bought: { string } = {}
		ctx.BiomeControls.Bought:Connect(function(biome: string)
			table.insert(bought, biome)
		end)

		-- A biome open since before the player joined is no purchase.
		pushState({ biomes = { "Meadow" } })
		ctx.BiomeControls.buy("Swamp")
		local beforeState = ctx.BiomeControls.buying()
		pushState({ biomes = { "Meadow", "Swamp" } })
		pushState({ biomes = { "Meadow", "Swamp" } })

		expect(beforeState).toBe("Swamp")
		expect(ctx.BiomeControls.buying()).toBeNil()
		expect(bought).toEqual({ "Swamp" })
	end)
end)

-- Has the server hold its answers, and returns the function that gives the oldest one.
local function holdAnswer(): (result: unknown) -> ()
	local answers: { (result: unknown) -> () } = {}
	harness.answers.BuyBiome = function(): unknown
		local waiting = coroutine.running()
		table.insert(answers, function(result: unknown)
			task.spawn(waiting, result)
		end)
		return coroutine.yield()
	end
	return function(result: unknown)
		assert(table.remove(answers, 1), "expected a purchase that waits")(result)
	end
end

describe("BiomeControls and a biome that is open", function()
	it("asks for nothing", function()
		pushState({ biomes = { "Meadow", "Swamp" } })
		ctx.BiomeControls.buy("Swamp")

		expect(#harness.sent).toBe(0)
	end)
end)

describe("BiomeControls and an answer that does not come", function()
	it("stops waiting in the end, so that the player may ask again", function()
		holdAnswer()
		local seen: { string } = {}
		ctx.BiomeControls.BuyingChanged:Connect(function(biome: string?)
			table.insert(seen, biome or "none")
		end)

		ctx.BiomeControls.buy("Swamp")
		ClientHarness.advance(harness, TOO_LONG)
		local afterwards, sent = ctx.BiomeControls.buying(), #harness.sent
		ctx.BiomeControls.buy("Swamp")

		expect(afterwards).toBeNil()
		expect(sent).toBe(1)
		expect(#harness.sent).toBe(2)
		expect(seen).toEqual({ "Swamp", "none", "Swamp" })
	end)

	it("keeps waiting for the state of a purchase that was accepted", function()
		ctx.BiomeControls.buy("Swamp")
		ClientHarness.advance(harness, TOO_LONG)

		expect(ctx.BiomeControls.buying()).toBe("Swamp")
	end)

	it("says nothing of a late refusal, and tells a late purchase once", function()
		local answer, codes, bought = holdAnswer(), refusals(), {}
		ctx.BiomeControls.Bought:Connect(function(biome: string)
			table.insert(bought, biome)
		end)
		ctx.BiomeControls.buy("Swamp")
		ClientHarness.advance(harness, TOO_LONG)
		ctx.BiomeControls.buy("Swamp")
		ClientHarness.advance(harness, TOO_LONG)

		answer(Result.fail("no_coins"))
		answer(Result.ok(nil))
		pushState({ biomes = { "Meadow", "Swamp" } })
		pushState({ biomes = { "Meadow", "Swamp" } })

		expect(codes).toEqual({})
		expect(bought).toEqual({ "Swamp" })
		expect(ctx.BiomeControls.buying()).toBeNil()
	end)
end)

describe("BiomeControls and the Legendary", function()
	it("fires LegendaryChanged on every message, two of the same biome in a row too", function()
		local seen: { string } = {}
		ctx.BiomeControls.LegendaryChanged:Connect(function(view)
			table.insert(seen, if view then view.species else "none")
		end)
		local view = { species = "swamp_legendary", biome = "Swamp" }

		pushState({ legendary = view })
		pushState({
			legendary = { species = view.species, biome = "Swamp", at = { x = 5, z = -800 } },
		})
		local alive = ctx.BiomeControls.legendary()
		pushState({}, { "legendary" })

		expect(seen).toEqual({ "swamp_legendary", "swamp_legendary", "none" })
		expect(alive).toEqual({ species = view.species, biome = "Swamp", at = { x = 5, z = -800 } })
		expect(ctx.BiomeControls.legendary()).toBeNil()
	end)

	it("tells each step of the story of the Legendary, and none with something missing", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local seen = {}
		ctx.BiomeControls.LegendaryStory:Connect(function(story)
			table.insert(seen, `{story.stage} {story.who} {story.biome or "-"}`)
		end)
		local first = { number = 1, stage = "caught", species = "swamp_legendary", who = "Kid1" }
		pushState({ legendaryStory = first })
		local second = table.clone(first) :: { [string]: unknown }
		second.number, second.stage, second.biome = 2, "escaped", "Swamp"
		pushState({ legendaryStory = second })
		pushState({ legendaryStory = { number = 3, stage = "eaten", species = "x", who = "Kid1" } })
		pushState({ legendaryStory = { number = 4, stage = "home", species = "swamp_legendary" } })

		expect(seen).toEqual({ "caught Kid1 -", "escaped Kid1 Swamp" })
	end)
end)

describe("BiomeControls and what is no Legendary", function()
	it("ignores a legendary state without a species and a biome", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		jest.spyOn(Log, "warn").mockImplementation(function() end)

		for _, wrong in
			{ { species = 4 }, { at = 7 }, { at = { x = 5 } }, { at = { x = 5, z = 0 / 0 } } } :: { any }
		do
			local species = wrong.species or "swamp_legendary"
			pushState({ legendary = { species = species, biome = "Swamp", at = wrong.at } })
			expect(ctx.BiomeControls.legendary()).toBeNil()
		end
	end)
end)
