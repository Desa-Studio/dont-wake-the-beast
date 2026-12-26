--!strict
-- Tests for WakeRules: which carried beast wakes up first and what is said of it in seconds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DangerConfig = require(ReplicatedStorage.Shared.Config.Danger)
local WakeRules = require(ReplicatedStorage.Shared.Rules.WakeRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local function bar(value: number, rate: number): { value: number, at: number, rate: number }
	return { value = value, at = 1000, rate = rate }
end

describe("WakeRules.first", function()
	it("is the one with the fewest seconds left, not the one with the lowest bar", function()
		expect(WakeRules.first({ bar(15, 0.7), bar(20, 3.2) }, 1000)).toBe(2)
	end)

	it("leaves out those that are awake and those whose bar does not fall", function()
		expect(WakeRules.first({ bar(0, 2), bar(5, 0), bar(90, 1) }, 1000)).toBe(3)
		expect(WakeRules.first({ bar(0, 2), bar(5, 0) }, 1000)).toBeNil()
		expect(WakeRules.first({}, 1000)).toBeNil()
	end)
end)

describe("WakeRules.count", function()
	it("says whole seconds, rounded up, from ten on", function()
		expect(WakeRules.count(10.1)).toBeNil()
		expect(WakeRules.count(10)).toBe(10)
		expect(WakeRules.count(6.2)).toBe(7)
		expect(WakeRules.count(0.1)).toBe(1)
	end)

	it("says the seconds of the danger as that begins", function()
		expect(WakeRules.count(DangerConfig.Seconds)).toBe(DangerConfig.Seconds)
		expect(WakeRules.count(DangerConfig.Seconds + 0.01)).toBe(DangerConfig.Seconds + 1)
	end)

	it("does not go back up for a hair, nor to nothing", function()
		expect(WakeRules.count(7.01, 7)).toBe(7)
		expect(WakeRules.count(10.2, 10)).toBe(10)
	end)

	it("goes up once there is more time for real, and down at once", function()
		expect(WakeRules.count(8.4, 7)).toBe(9)
		expect(WakeRules.count(14, 7)).toBeNil()
		expect(WakeRules.count(3.4, 7)).toBe(4)
	end)
end)
