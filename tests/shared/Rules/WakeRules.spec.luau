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

-- The bar of one that does not get to wake up.
local function kept(
	value: number,
	rate: number
): { value: number, at: number, rate: number, isKept: boolean }
	return { value = value, at = 1000, rate = rate, isKept = true }
end

describe("WakeRules.calmed", function()
	it("is the one that wakes up first, though another bar is lower", function()
		expect(WakeRules.calmed({ bar(15, 0.7), bar(20, 3.2) }, 1000)).toBe(2)
	end)

	it("is one already awake before any other", function()
		expect(WakeRules.calmed({ bar(6, 3.2), bar(0, 2) }, 1000)).toBe(2)
		expect(WakeRules.calmed({ bar(6, 3.2), bar(0, 0) }, 1000)).toBe(2)
	end)

	it("is not one that does not get to wake up, unless there is no other", function()
		expect(WakeRules.calmed({ kept(16, 3) :: any, bar(40, 1) }, 1000)).toBe(2)
		expect(WakeRules.calmed({ kept(20, 3), kept(16, 2) }, 1000)).toBe(2)
	end)

	it(
		"is the lowest while none is about to wake up: what a pothole takes is the same for all",
		function()
			expect(WakeRules.calmed({ bar(15, 0.7), bar(60, 3.2) }, 1000)).toBe(1)
			expect(WakeRules.calmed({ bar(95, 3.2), bar(60, 1.8) }, 1000)).toBe(2)
		end
	)

	it(
		"is one that does not get to wake up once the others have no room for a whole Calm",
		function()
			expect(WakeRules.calmed({ kept(15, 3) :: any, bar(65, 3.2) }, 1000)).toBe(2)
			expect(WakeRules.calmed({ kept(15, 3) :: any, bar(66, 3.2) }, 1000)).toBe(1)
			expect(WakeRules.calmed({ kept(15, 3) :: any, bar(98, 1) }, 1000)).toBe(1)
		end
	)

	it("is the lowest when none has room for a whole Calm", function()
		expect(WakeRules.calmed({ bar(90, 1), bar(70, 1), bar(100, 1) }, 1000)).toBe(2)
		expect(WakeRules.calmed({ kept(90, 1) :: any, bar(70, 1) }, 1000)).toBe(2)
	end)

	it("is the lowest while something holds them all, and nil without any", function()
		expect(WakeRules.calmed({ bar(40, 0), bar(20, 0) }, 1000)).toBe(2)
		expect(WakeRules.calmed({}, 1000)).toBeNil()
	end)
end)

describe("WakeRules.calmed and what the bar says", function()
	it("is always the one whose seconds the bar says", function()
		local rng, said = Random.new(7), 0
		for _ = 1, 4000 do
			local bars = {}
			for _ = 1, rng:NextInteger(1, 6) do
				local one = if rng:NextNumber() < 0.2 then kept else bar
				table.insert(bars, one(rng:NextNumber(1, 100), rng:NextNumber(0.6, 3.2)) :: any)
			end
			local first = WakeRules.first(bars, 1000)
			if first and WakeRules.count(bars[first].value / bars[first].rate) then
				said += 1
				expect(WakeRules.calmed(bars, 1000)).toBe(first)
			end
		end
		expect(said > 500).toBe(true)
	end)
end)
