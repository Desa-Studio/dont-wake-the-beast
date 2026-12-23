--!strict
-- Tests for the shortcut of DevTools for the trials of the collection (R001-T088): the four species
-- of a biome go home through Trip, as captures do, and the reward can be collected.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000004
-- How far into Swamp a player stands, in studs.
local INSIDE = 20

local h: ServerHarness.Harness

-- Boots every module of Main, with the shortcuts when `withTools`.
local function boot(withTools: boolean)
	jest.resetModules()
	h = ServerHarness.boot({ modules = HarnessModules.withDevTools(), devTools = withTools })
end

beforeEach(function()
	boot(true)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Puts `player` inside Swamp.
local function toSwamp(player: Player)
	local z = -(WorldLayout.biome("Swamp").start + INSIDE)
	ServerHarness.moveTo(h, player, Vector3.new(0, 3, z))
end

describe("DevTools.deliverBiome", function()
	it("delivers the four of a biome like any other delivery", function()
		local player, session = PenSteps.seeded(h, A, {})
		local count = 0
		h.ctx.Trip.BeastDelivered:Connect(function(who: Session)
			expect(who).toBe(session)
			count += 1
		end)

		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = true, value = 4 })

		expect(count).toBe(4)
		expect(#h.ctx.Pen.entriesOf(session)).toBe(4)
		expect(CollectionSteps.collectionOf(session)).toEqual(CollectionSteps.meadow())
		expect(CollectionSteps.claim(h, session, "Meadow")).toEqual({ ok = true, value = 5000 })
	end)

	it("delivers those of the biome the player stands in", function()
		local player, session = PenSteps.seeded(h, A, { biomes = { "Swamp" } })
		toSwamp(player)

		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = true, value = 4 })

		expect(CollectionSteps.collectionOf(session)).toEqual({
			swamp_common = { Normal = true },
			swamp_uncommon = { Normal = true },
			swamp_rare = { Normal = true },
			swamp_epic = { Normal = true },
		})
	end)
end)

describe("DevTools.deliverBiome from the plaza", function()
	it("goes on with the next open biome once one has its four", function()
		local player, session = PenSteps.seeded(h, A, {})
		assert(h.ctx.DevTools.openBiomes(player).ok, "expected the biomes")

		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = true, value = 4 })
		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = true, value = 4 })
		-- Ten fit in the pen: the player makes room for the four of each biome after Swamp.
		for _ = 1, 3 do
			for _ = 1, 4 do
				local sale = { index = 1, species = h.ctx.Pen.entriesOf(session)[1].species }
				assert(ServerHarness.act(h, session, "SellBeast", sale).ok, "expected a sale")
				-- No faster than the action lets a player sell.
				h.clock:advance(1)
			end
			expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = true, value = 4 })
		end

		expect(h.ctx.Collection.isComplete(session)).toBe(true)
		h.clock:advance(1)
		for _, biome in Biome.Names do
			expect(CollectionSteps.claim(h, session, biome).ok).toBe(true)
			h.clock:advance(1)
		end
	end)

	it("skips a biome that is closed and starts again when none is left", function()
		local player, session = PenSteps.seeded(h, A, { collection = CollectionSteps.meadow() })

		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = true, value = 4 })

		expect(CollectionSteps.collectionOf(session)).toEqual(CollectionSteps.meadow())
		expect(#h.ctx.Pen.entriesOf(session)).toBe(4)
	end)
end)

describe("DevTools.deliverBiome refused", function()
	it("stops at a full pen, says so and leaves no beast behind", function()
		local beasts = PenSteps.beasts(8, "meadow_common")
		local player, session = PenSteps.seeded(h, A, { beasts = beasts })
		local wild = #h.ctx.Beasts.all()

		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = false, code = "pen_full" })

		expect(#h.ctx.Pen.entriesOf(session)).toBe(10)
		local states: { string } = {}
		for index, beast in h.ctx.Beasts.all() do
			if index > wild then
				table.insert(states, beast.state)
			end
		end
		expect(states).toEqual({ "Penned", "Penned", "Gone" })
	end)

	it("says that the biome is closed or that the player carries, and delivers nothing", function()
		local player, session = PenSteps.seeded(h, A, {})
		toSwamp(player)
		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = false, code = "locked" })

		local carried = PenSteps.carry(h, player, session)
		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = false, code = "carrying" })

		expect(h.ctx.Trip.cargoOf(session)).toEqual({ carried })
		expect(h.ctx.Pen.entriesOf(session)).toEqual({})
	end)

	it("does nothing without a profile or without the shortcuts", function()
		local loading = h.players:join(A)
		expect(h.ctx.DevTools.deliverBiome(loading)).toEqual({ ok = false, code = "not_ready" })

		ServerHarness.destroy(h)
		boot(false)
		local player, session = PenSteps.seeded(h, A, {})
		expect(h.ctx.DevTools.deliverBiome(player)).toEqual({ ok = false, code = "disabled" })
		expect(h.ctx.Pen.entriesOf(session)).toEqual({})
	end)
end)

describe("The prompt of the collection", function()
	it("answers to U and to ButtonL3", function()
		local prompt: ProximityPrompt? = nil
		for _, item in h.root:GetDescendants() do
			if item:IsA("ProximityPrompt") and item.KeyboardKeyCode == Enum.KeyCode.U then
				prompt = item
			end
		end

		local found = assert(prompt, "expected a prompt that answers to U")
		expect(found.ActionText).toBe("Deliver the next biome's four")
		expect(found.GamepadKeyCode).toBe(Enum.KeyCode.ButtonL3)
	end)
end)
