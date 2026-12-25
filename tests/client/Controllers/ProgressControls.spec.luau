--!strict
-- Tests for ProgressControls: what the progress HUD and the rebirth panel read and ask for.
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

-- 100 Speed at 1000 s of server time, 5 per second, no Energy Drink.
local TRAINING = table.freeze({ speed = 100, at = 1000, rate = 5, boostedUntil = 0 })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Set by a test whose fake server holds its answer; afterEach lets it go.
local released = true

beforeEach(function()
	-- The controllers keep their state in the module, so every test loads a fresh copy.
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

-- How many requests named `name` were sent so far.
local function sentCount(name: string): number
	local count = 0
	for _, sent in harness.sent do
		count += if sent.name == name then 1 else 0
	end
	return count
end

describe("ProgressControls state", function()
	it("reads speed, training, rebirths, carts and drink from the state", function()
		pushState({ speed = 1500, training = TRAINING, rebirths = 2, carts = 1, drinkUntil = 1300 })

		local progress = ctx.ProgressControls
		expect(progress.speed()).toBe(1500)
		expect(progress.training()).toEqual(TRAINING)
		expect(progress.rebirths()).toBe(2)
		expect(progress.carts()).toBe(1)
		expect(progress.drinkUntil()).toBe(1300)

		pushState({}, { "training", "drinkUntil" })
		expect(progress.training()).toBeNil()
		expect(progress.drinkUntil()).toBeNil()
	end)

	it("computes the live Speed with TreadmillRules while training", function()
		pushState({ speed = 100, training = { speed = 100, at = 10, rate = 5, boostedUntil = 0 } })

		expect(ctx.ProgressControls.speedAt(20)).toBe(150)

		pushState({ speed = 150 }, { "training" })
		expect(ctx.ProgressControls.speedAt(30)).toBe(150)
	end)
end)

describe("ProgressControls state of the wrong shape", function()
	it("ignores a training state that is not a Training", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		pushState({ training = TRAINING })

		pushState({ training = { speed = "fast", at = 1000, rate = 5, boostedUntil = 0 } })
		pushState({ training = { speed = 100, at = 1000, rate = -5, boostedUntil = 0 } })
		pushState({ training = 7 })

		expect(ctx.ProgressControls.training()).toEqual(TRAINING)
		expect(#warn.mock.calls).toBe(3)
	end)

	it("ignores a rebirths count that is not a whole number in range", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		pushState({ rebirths = 1, speed = 10 })

		pushState({ rebirths = 1.5 })
		pushState({ rebirths = 99 })
		pushState({ speed = -1 })

		expect(ctx.ProgressControls.rebirths()).toBe(1)
		expect(ctx.ProgressControls.speed()).toBe(10)
		expect(#warn.mock.calls).toBe(3)
	end)
end)

describe("ProgressControls intents", function()
	it("sends Mount, Dismount, BuyEnergyDrink and Rebirth", function()
		local progress = ctx.ProgressControls
		progress.mount()
		progress.dismount()
		progress.buyDrink()
		progress.rebirth()

		expect(ClientHarness.sentNames(harness)).toEqual({
			"TreadmillMount",
			"TreadmillDismount",
			"BuyEnergyDrink",
			"Rebirth",
		})
	end)

	it("fires Refused with the code of a refused request", function()
		harness.answers.Rebirth = function()
			return Result.fail("needs_speed")
		end
		local codes: { string } = {}
		ctx.ProgressControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)

		ctx.ProgressControls.rebirth()

		expect(codes).toEqual({ "needs_speed" })
	end)

	it("sends each request once while it waits for its answer", function()
		released = false
		harness.answers.Rebirth = function()
			while not released do
				task.wait()
			end
			return Result.ok(true)
		end

		ctx.ProgressControls.rebirth()
		ctx.ProgressControls.rebirth()
		expect(sentCount("Rebirth")).toBe(1)

		released = true
		task.wait()
		task.wait()
		ctx.ProgressControls.rebirth()
		expect(sentCount("Rebirth")).toBe(2)
	end)
end)

describe("ProgressControls bubbles", function()
	it("reads since when the bubbles come out", function()
		expect(ctx.ProgressControls.bubblesFrom()).toBeNil()
		pushState({ bubblesFrom = 1000 })
		expect(ctx.ProgressControls.bubblesFrom()).toBe(1000)
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		pushState({ bubblesFrom = "now" })
		expect(ctx.ProgressControls.bubblesFrom()).toBe(1000)
		expect(#warn.mock.calls).toBe(1)
		pushState({}, { "bubblesFrom" })
		expect(ctx.ProgressControls.bubblesFrom()).toBeNil()
	end)

	it("reads whether the player needs to be told that a bubble bursts", function()
		expect(ctx.ProgressControls.needsBubbleTip()).toBe(false)
		pushState({ bubbleTip = true })
		expect(ctx.ProgressControls.needsBubbleTip()).toBe(true)
		pushState({ bubbleTip = "yes" })
		expect(ctx.ProgressControls.needsBubbleTip()).toBe(false)
	end)

	it("asks for a bubble, says at once that it popped and keeps quiet about a refusal", function()
		harness.answers.PopBubble = function()
			return Result.fail("not_ready")
		end
		local pops, refusals = 0, 0
		ctx.ProgressControls.BubblePopped:Connect(function()
			pops += 1
		end)
		ctx.ProgressControls.Refused:Connect(function()
			refusals += 1
		end)

		ctx.ProgressControls.popBubble(3)

		expect(harness.sent[1].name).toBe("PopBubble")
		expect(harness.sent[1].args).toEqual({ bubble = 3 })
		expect({ pops, refusals }).toEqual({ 1, 0 })
	end)
end)

describe("ProgressControls bubbles one after the other", function()
	it("asks anew for the same number of another training", function()
		harness.answers.PopBubble = function()
			return Result.fail("not_ready")
		end
		ctx.ProgressControls.popBubble(1)
		ctx.ProgressControls.popBubble(1)
		expect(sentCount("PopBubble")).toBe(2)
		expect(harness.sent[2].opId).never.toBe(harness.sent[1].opId)
	end)

	it("asks for the next one while the last has no answer yet", function()
		released = false
		harness.answers.PopBubble = function()
			while not released do
				task.wait()
			end
			return Result.ok(5)
		end
		ctx.ProgressControls.popBubble(1)
		ctx.ProgressControls.popBubble(2)
		expect(sentCount("PopBubble")).toBe(2)
	end)
end)
