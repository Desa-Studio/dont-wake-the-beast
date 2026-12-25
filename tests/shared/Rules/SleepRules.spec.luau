--!strict
-- Tests for SleepRules: the sleep bar of a carried beast as a function of time, its bumps, Calm,
-- pauses and the mood it shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type SleepState = TripTypes.SleepState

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

	it("starts no higher than SleepMax and no lower than 0", function()
		expect(start(150, 0, 2).value).toBe(100)
		expect(SleepRules.emptyAt(start(150, 0, 2))).toBe(50)
		expect(start(-5, 0, 2).value).toBe(0)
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

	it("refuses a negative loss", function()
		expect(function()
			SleepRules.bump(start(90, 0, 0), 0, -20)
		end).toThrow("loss")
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

	it("a bump on a paused bar takes the loss and leaves it paused", function()
		local paused = SleepRules.pause(start(100, 0, 2), 10)

		expect(SleepRules.bump(paused, 20, 8)).toEqual({ value = 72, at = 20, rate = 0 })
	end)

	it("a calm on a paused bar adds CalmGain and leaves it paused", function()
		local paused = SleepRules.pause(start(50, 0, 2), 10)

		expect(SleepRules.calm(paused, 20)).toEqual({ value = 65, at = 20, rate = 0 })
	end)
end)

-- Holds a bar that falls 2 per second: the service's count of causes that stop it (D58).
local function hold(state: SleepState, now: number, holds: number): SleepState
	return SleepRules.hold(state, now, 2, holds)
end

describe("SleepRules.hold", function()
	it("keeps a bar stopped in the delivery zone after a Calm in it ends", function()
		local zone = hold(start(50, 0, 2), 10, 1) -- 30 at t=10
		local calming = hold(zone, 11, 2)
		local calmed = hold(SleepRules.calm(calming, 13), 13, 1)

		expect(meterAt(calmed, 14)).toBe(65)
		expect(calmed.rate).toBe(0)
	end)

	it("keeps a bar stopped while two Calms overlap and resumes it after the last", function()
		local first = hold(start(100, 0, 2), 10, 1) -- 80 at t=10
		local firstEnds = hold(hold(first, 11, 2), 12, 1)
		local lastEnds = hold(firstEnds, 13, 0)

		expect(meterAt(firstEnds, 12.5)).toBe(80)
		expect(meterAt(lastEnds, 15)).toBe(76)
	end)

	it("resumes at baseRate from the moment the last hold is released", function()
		local held = SleepRules.hold(start(100, 0, 2), 10, 3, 1)

		expect(meterAt(SleepRules.hold(held, 500, 3, 0), 510)).toBe(50)
	end)

	it("changes nothing when called again with the same holds", function()
		local held = hold(start(100, 0, 2), 10, 1)
		local running = start(100, 0, 2)

		expect(hold(held, 20, 1)).toEqual({ value = 80, at = 10, rate = 0 })
		expect(hold(running, 20, 0)).toEqual({ value = 100, at = 0, rate = 2 })
	end)

	it("refuses a negative hold count", function()
		expect(function()
			hold(start(100, 0, 2), 10, -1)
		end).toThrow("holds")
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

	it("refuses a negative drain, which would make the bar grow", function()
		expect(function()
			SleepRules.rateFor(-2, 0)
		end).toThrow("drain")
	end)
end)

describe("SleepRules.lowest and immutability", function()
	it("picks the lowest bar at that moment", function()
		local states = { start(90, 0, 1), start(50, 0, 0), start(60, 0, 3) }

		expect(SleepRules.lowest(states, 5)).toBe(3)
		expect(SleepRules.lowest({}, 5)).toBeNil()
	end)

	it("picks the first of two equal bars", function()
		local states = { start(70, 0, 0), start(40, 0, 0), start(40, 0, 0) }

		expect(SleepRules.lowest(states, 5)).toBe(2)
	end)

	it("skips a bar whose meter is not a number", function()
		local broken = { value = 0 / 0, at = 0, rate = 0 }
		local brokenRate = { value = 10, at = 0, rate = 0 / 0 }
		local states = { broken, start(60, 0, 0), brokenRate, start(70, 0, 0) }

		expect(SleepRules.lowest(states, 5)).toBe(2)
		expect(SleepRules.lowest({ broken, brokenRate }, 5)).toBeNil()
	end)

	it("tells what a bar lost at once from what the time took", function()
		local before = start(80, 100, 2)
		expect(SleepRules.lost(before, start(64, 103, 2))).toBe(10)
		expect(SleepRules.lost(before, start(74, 103, 0))).toBe(0)
		expect(SleepRules.lost(before, start(100, 103, 2))).toBe(0)
		expect(SleepRules.lost(start(3, 100, 0), start(0, 101, 0))).toBe(3)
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

describe("SleepRules.kept", function()
	it("is what the bar held, within what a loose beast may have", function()
		for held, kept in { [0] = 20, [19] = 20, [20] = 20, [35] = 35, [50] = 50, [100] = 50 } do
			expect(SleepRules.kept(held)).toBe(kept)
		end
	end)
end)
