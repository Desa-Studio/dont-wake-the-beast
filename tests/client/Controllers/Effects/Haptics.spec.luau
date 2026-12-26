--!strict
-- Tests for Effects/Haptics (spec 013): which vibration the player is given at each moment, and when none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local EffectSteps = require(ReplicatedStorage.Tests.client.Controllers.Effects.EffectSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local COMMON = "meadow_common"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- What the player was given to feel, in order.
local vibrations: { string }

beforeEach(function()
	jest.resetModules()
	vibrations = {}
	local Vibration = require(ReplicatedStorage.Shared.Infra.Vibration)
	jest.spyOn(Vibration, "play").mockImplementation(function(name: string)
		table.insert(vibrations, name)
	end)
	harness, ctx = EffectSteps.boot()
	harness.preferredInput = Enum.PreferredInput.Touch
	EffectSteps.join()
	table.clear(vibrations)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

type Bar = { id: string, value: number, rate: number, least: number?, isKept: boolean? }

-- The server says how each bar of the cargo goes: what it holds now, what it loses each second, what it does not go
-- under and whether that beast does not get to wake up.
local function carry(bars: { Bar })
	local trip = {}
	for _, bar in bars do
		local now = harness.clock:now()
		table.insert(trip, {
			id = bar.id,
			species = COMMON,
			value = bar.value,
			at = now,
			rate = bar.rate,
			least = bar.least,
			isKept = bar.isKept,
		})
	end
	EffectSteps.send({ trip = trip })
end

-- Lets `seconds` go by, a frame each tenth.
local function pass(seconds: number)
	for _ = 1, math.round(seconds * 10) do
		harness.clock:advance(0.1)
		EffectSteps.frame(0.1)
	end
end

local function bump(hazard: string)
	ClientHarness.notice(harness, { kind = "bump", hazard = hazard })
end

-- The beast `id` gets away awake, lost by `lostBy`.
local function escape(id: string, lostBy: number)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(4, 0, 0))
	model:SetAttribute("BeastId", id)
	ClientHarness.check(harness)
	model:SetAttribute("State", "Loose")
	model:SetAttribute("LostBy", lostBy)
	model:SetAttribute("Awake", true)
	task.wait()
end

describe("Haptics on the way", function()
	it("tells a stumble from a blow", function()
		for _, hazard in { "pothole", "rock", "jump", "guard", "ram" } do
			bump(hazard)
			pass(2)
		end

		expect(vibrations).toEqual({ "Stumble", "Stumble", "Stumble", "Ram", "Ram" })
	end)

	it("does not go on for who stumbles again and again", function()
		for _ = 1, 10 do
			bump("jump")
			pass(0.1)
		end

		expect(vibrations).toEqual({ "Stumble" })
	end)

	it("says nothing of the steps of a mother nor of her waking up", function()
		ClientHarness.notice(harness, { kind = "guard", event = "woke" })
		ctx.GuardView.Stepped:Fire(1)
		pass(1)

		expect(vibrations).toEqual({})
	end)

	it("celebrates a beast that got home, once for all that came in together", function()
		carry({ { id = "a", value = 90, rate = 1 }, { id = "b", value = 90, rate = 1 } })
		pass(0.1)
		local pen = {}
		for _ = 1, 7 do
			table.insert(pen, { species = COMMON })
		end
		EffectSteps.send({ trip = {}, pen = pen })
		pass(1)

		expect(vibrations).toEqual({ "Prize" })
	end)
end)

describe("Haptics of a beast that wakes up", function()
	it("beats once a second for the last four, and then wakes up once", function()
		carry({ { id = "a", value = 60, rate = 10 } })
		pass(1.5)
		expect(vibrations).toEqual({})

		pass(4.4)
		expect(vibrations).toEqual({ "Heartbeat", "Heartbeat", "Heartbeat", "Heartbeat" })

		pass(4)
		expect(vibrations[5]).toBe("Awake")
		expect(#vibrations).toBe(5)
	end)

	it("does not beat again for one that is late to wake up", function()
		carry({ { id = "a", value = 5, rate = 10, least = 1 } })
		pass(3)
		carry({ { id = "a", value = 2, rate = 10 } })
		pass(0.1)
		expect(vibrations).toEqual({ "Heartbeat" })
	end)

	it("beats for none that does not get to wake up", function()
		carry({ { id = "a", value = 20, rate = 5, isKept = true } })
		pass(3)
		expect(vibrations).toEqual({})
		carry({
			{ id = "a", value = 15, rate = 5, isKept = true },
			{ id = "b", value = 25, rate = 5 },
		})
		pass(0.8)
		expect(vibrations).toEqual({})
		pass(0.4)
		expect(vibrations).toEqual({ "Heartbeat" })
	end)

	it("stops beating for a beast that is calmed", function()
		carry({ { id = "a", value = 25, rate = 10 } })
		pass(0.1)
		carry({ { id = "a", value = 24, rate = 0 } })
		pass(5)
		carry({ { id = "a", value = 80, rate = 10 } })
		pass(1)

		expect(vibrations).toEqual({ "Heartbeat" })
	end)
end)

describe("Haptics of a beast that got away", function()
	it("wakes up once when the offer of a Second Chance opens and the beast runs later", function()
		carry({ { id = "a", value = 0, rate = 0 } })
		pass(0.1)
		pass(8)
		EffectSteps.send({ trip = {} })
		escape("a", harness.userId)
		pass(1)

		expect(vibrations).toEqual({ "Awake" })
	end)

	it("wakes up for a beast that was gone before the bar was seen empty", function()
		carry({ { id = "a", value = 90, rate = 10 } })
		pass(0.1)
		EffectSteps.send({ trip = {} })
		escape("a", harness.userId)

		expect(vibrations).toEqual({ "Awake" })
	end)

	it("says nothing of a beast another player lost", function()
		escape("z", 7)

		expect(vibrations).toEqual({})
	end)

	it("tells each beast of a cart", function()
		carry({ { id = "a", value = 0, rate = 0 }, { id = "b", value = 90, rate = 1 } })
		pass(1)
		carry({ { id = "a", value = 0, rate = 0 }, { id = "b", value = 0, rate = 0 } })
		pass(5)

		expect(vibrations).toEqual({ "Awake", "Awake" })
	end)
end)

describe("Haptics and who feels them", function()
	it("vibrates for a gamepad and not for who plays with a keyboard", function()
		harness.preferredInput = Enum.PreferredInput.KeyboardAndMouse
		bump("rock")
		pass(2)
		expect(vibrations).toEqual({})

		harness.preferredInput = Enum.PreferredInput.Gamepad
		bump("rock")
		expect(vibrations).toEqual({ "Stumble" })
	end)

	it("does nothing for who turned it off, and comes back", function()
		ctx.Effects.setVibration(false)
		bump("rock")
		pass(2)
		expect(vibrations).toEqual({})

		ctx.Effects.setVibration(true)
		bump("rock")
		expect(vibrations).toEqual({ "Stumble" })
	end)
end)
