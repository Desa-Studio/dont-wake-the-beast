--!strict
-- Tests for EffectsRules: how many effects show in Auto, which drops once on a device that runs slow
-- and never comes back by itself, how a phone starts in Low and goes up once, and how the player's own
-- choice goes over it (decision D98 and T-D01 of spec 010).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EffectsRules = require(ReplicatedStorage.Shared.Rules.EffectsRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Auto = EffectsRules.Auto

local WARMUP = 15
local FAST = 1 / 60
local SLOW = 1 / 25

-- `auto` after `seconds` of frames of `frame` seconds.
local function run(auto: Auto, seconds: number, frame: number): Auto
	for _ = 1, math.round(seconds / frame) do
		auto = EffectsRules.step(auto, frame)
	end
	return auto
end

-- A device that has just stopped loading, without a slow frame so far.
local function warm(): Auto
	return run(EffectsRules.start(nil), WARMUP + 1, FAST)
end

describe("EffectsRules.start", function()
	it("starts low on a device set to low quality", function()
		expect(EffectsRules.start(1).detail).toBe("Low")
		expect(EffectsRules.start(3).detail).toBe("Low")
		expect(EffectsRules.start(4).detail).toBe("High")
		expect(EffectsRules.start(10).detail).toBe("High")
		expect(EffectsRules.start(nil).detail).toBe("High")
		-- The automatic level, as the engine numbers it.
		expect(EffectsRules.start(0).detail).toBe("High")
	end)
end)

describe("EffectsRules.step", function()
	it("drops after five slow seconds", function()
		-- Slow from the start: the time to load does not count.
		local auto = run(EffectsRules.start(nil), WARMUP, SLOW)

		expect(run(auto, 4.8, SLOW).detail).toBe("High")
		expect(run(auto, 5.2, SLOW).detail).toBe("Low")
	end)

	it("drops a device that slows down later, a moment after the five seconds", function()
		-- The average takes that moment to forget the fast frames.
		expect(run(warm(), 5, SLOW).detail).toBe("High")
		expect(run(warm(), 8, SLOW).detail).toBe("Low")
	end)

	it("stays high at thirty frames per second", function()
		expect(run(warm(), 60, 1 / 30).detail).toBe("High")
	end)

	it("ignores the first fifteen seconds", function()
		local loaded = run(EffectsRules.start(nil), WARMUP, 0.2)

		expect(loaded.detail).toBe("High")
		-- Nor do they count later: the device that runs well once loaded keeps its effects.
		expect(run(loaded, 30, FAST).detail).toBe("High")
	end)

	it("ignores one long hitch", function()
		local auto = EffectsRules.step(warm(), 2)

		expect(auto.detail).toBe("High")
		expect(run(auto, 10, FAST).detail).toBe("High")
	end)

	it("starts the count again after a good second", function()
		local auto = run(warm(), 4, SLOW)
		auto = run(auto, 2, FAST)

		expect(run(auto, 4, SLOW).detail).toBe("High")
	end)

	it("never climbs back on its own", function()
		local low = run(warm(), 8, SLOW)
		expect(low.detail).toBe("Low")

		expect(run(low, 120, FAST).detail).toBe("Low")
	end)
end)

describe("EffectsRules on a phone", function()
	local LOADED = WARMUP + 1

	it("starts low while nobody chose a quality, and as the player saved it otherwise", function()
		expect(EffectsRules.start(nil, true).detail).toBe("Low")
		expect(EffectsRules.start(0, true).detail).toBe("Low")
		expect(EffectsRules.start(8, true).detail).toBe("High")
		expect(EffectsRules.start(2, true).detail).toBe("Low")
	end)

	it("goes up once the game is loaded and has run well for five seconds", function()
		local auto = run(EffectsRules.start(nil, true), LOADED + 3, FAST)
		expect(auto.detail).toBe("Low")
		expect(run(auto, 3, FAST).detail).toBe("High")
	end)

	it(
		"stays low at thirty frames per second, and in one that only goes well now and then",
		function()
			expect(run(EffectsRules.start(nil, true), 120, 1 / 30).detail).toBe("Low")

			local auto = run(EffectsRules.start(nil, true), LOADED, FAST)
			for _ = 1, 10 do
				auto = run(run(auto, 3, FAST), 3, SLOW)
			end
			expect(auto.detail).toBe("Low")
		end
	)

	it("comes down for good if it cannot take them", function()
		local high = run(EffectsRules.start(nil, true), LOADED + 6, FAST)
		expect(high.detail).toBe("High")

		local low = run(high, 8, SLOW)
		expect(low.detail).toBe("Low")
		expect(run(low, 120, FAST).detail).toBe("Low")
	end)

	it("does not go up on a device whose player saved a low quality", function()
		expect(run(EffectsRules.start(2, true), 120, FAST).detail).toBe("Low")
	end)
end)

describe("EffectsRules average", function()
	it("averages the same at 30 and at 60 frames per second", function()
		-- What is left of an old average of 1/20 after two seconds at each pace.
		local function left(frame: number): number
			local before: Auto = { detail = "High", age = 100, slowFor = 0, average = 1 / 20 }
			return (run(before, 2, frame).average - frame) / (1 / 20 - frame)
		end

		expect(math.abs(left(1 / 30) / left(1 / 60) - 1)).toBeLessThan(0.05)
		expect(left(1 / 60)).toBeLessThan(0.2)
	end)
end)

describe("EffectsRules in fits and starts", function()
	it("counts a hitch of under half a second, which alone does not drop it", function()
		local before = warm()
		local auto = EffectsRules.step(before, 0.45)

		expect(auto.average).toBeGreaterThan(5 * before.average)
		expect(auto.age).toBeCloseTo(before.age + 0.45, 4)
		expect(run(auto, 10, FAST).detail).toBe("High")
	end)

	it("drops over 28 frames per second when they are uneven", function()
		-- Pairs of a short frame and a long one: 33 a second, but most of the time goes in the long ones.
		local auto = warm()
		for _ = 1, 10 / 0.06 do
			auto = EffectsRules.step(EffectsRules.step(auto, 0.01), 0.05)
		end

		expect(auto.detail).toBe("Low")
	end)
end)

describe("EffectsRules.detailFor", function()
	it("obeys the player over the device", function()
		local high, low = EffectsRules.start(nil), EffectsRules.start(1)

		expect(EffectsRules.detailFor("High", low)).toBe("High")
		expect(EffectsRules.detailFor("Low", high)).toBe("Low")
		expect(EffectsRules.detailFor("Auto", high)).toBe("High")
		expect(EffectsRules.detailFor("Auto", low)).toBe("Low")
	end)
end)
