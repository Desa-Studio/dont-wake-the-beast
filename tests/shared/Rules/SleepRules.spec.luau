--!strict
-- Tests for SleepRules: the sleep bar of a carried beast as a function of time, its bumps, Calm,
-- pauses and the mood it shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local start = SleepRules.start
local meterAt = SleepRules.meterAt

describe("SleepRules.meterAt", function()
	it("falls by rate times the seconds since at", function()
		expect(meterAt(start(100, 10, 2), 20)).toBe(80)
	end)

	it("never goes below 0", function()
		expect(meterAt(start(100, 10, 2), 70)).toBe(0)
	end)

	it("reads the value at a moment before at, as a client behind the server", function()
		expect(meterAt(start(100, 10, 2), 5)).toBe(100)
	end)
end)

describe("SleepRules.bump and calm", function()
	it("takes the loss from the value at that moment and moves at to it", function()
		local state = SleepRules.bump(start(100, 0, 2), 5, 8)

		expect(state).toEqual({ value = 82, at = 5, rate = 2 })
	end)

	it("does not bump below 0", function()
		expect(SleepRules.bump(start(10, 0, 0), 0, 12).value).toBe(0)
	end)

	it("calm turns 20 into 55 (E04)", function()
		expect(meterAt(SleepRules.calm(start(40, 0, 2), 10), 10)).toBe(55)
	end)

	it("calm never goes above 100", function()
		expect(SleepRules.calm(start(80, 0, 0), 0).value).toBe(100)
	end)
end)

describe("SleepRules.pause, resume and emptyAt", function()
	it("a paused bar keeps its value however long it waits", function()
		expect(meterAt(SleepRules.pause(start(100, 0, 2), 10), 500)).toBe(80)
	end)

	it("a resumed bar falls again from the moment it resumed", function()
		local paused = SleepRules.pause(start(100, 0, 2), 10)

		expect(meterAt(SleepRules.resume(paused, 500, 2), 510)).toBe(60)
	end)

	it("empties at the moment the bar reaches 0, and never while paused", function()
		expect(SleepRules.emptyAt(start(100, 10, 2))).toBe(60)
		expect(SleepRules.emptyAt(SleepRules.pause(start(100, 0, 2), 0))).toBe(math.huge)
	end)
end)

describe("SleepRules.stateOf and rateFor", function()
	it("is Asleep above 30, Restless from 30 down to above 0, and Awake at 0", function()
		expect(SleepRules.stateOf(30.01)).toBe("Asleep")
		expect(SleepRules.stateOf(30)).toBe("Restless")
		expect(SleepRules.stateOf(0.01)).toBe("Restless")
		expect(SleepRules.stateOf(0)).toBe("Awake")
	end)

	it("slows the drain by the reduction, for Soft Grip", function()
		expect(SleepRules.rateFor(2, 0)).toBe(2)
		expect(SleepRules.rateFor(2, 0.05)).toBeCloseTo(1.9)
		expect(function()
			SleepRules.rateFor(2, 1)
		end).toThrow("reduction")
		expect(function()
			SleepRules.rateFor(2, -0.1)
		end).toThrow("reduction")
	end)
end)

describe("SleepRules.lowest and immutability", function()
	it("picks the lowest bar at that moment", function()
		local states = { start(90, 0, 1), start(50, 0, 0), start(60, 0, 3) }

		expect(SleepRules.lowest(states, 5)).toBe(3)
		expect(SleepRules.lowest({}, 5)).toBeNil()
	end)

	it("returns new states and leaves the given one untouched", function()
		local given = start(100, 0, 2)
		local results = {
			SleepRules.bump(given, 5, 8),
			SleepRules.calm(given, 5),
			SleepRules.pause(given, 5),
			SleepRules.resume(given, 5, 3),
		}

		expect(table.isfrozen(given)).toBe(true)
		expect(given).toEqual({ value = 100, at = 0, rate = 2 })
		for _, result in results do
			expect(result).never.toBe(given)
			expect(table.isfrozen(result)).toBe(true)
		end
	end)
end)
