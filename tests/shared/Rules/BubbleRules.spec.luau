--!strict
-- Tests for BubbleRules: the bubbles of a training (spec 009, line E): one every Every seconds, worth at
-- most Share of what is trained meanwhile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local BUBBLES = Treadmill.Bubbles
local FROM = 1000

describe("BubbleRules.numberAt", function()
	it("has none until a whole Every has passed, and then the next one each Every", function()
		expect(BubbleRules.numberAt(FROM, FROM)).toBe(0)
		expect(BubbleRules.numberAt(FROM, FROM + BUBBLES.Every - 0.01)).toBe(0)
		expect(BubbleRules.numberAt(FROM, FROM + BUBBLES.Every)).toBe(1)
		expect(BubbleRules.numberAt(FROM, FROM + 3 * BUBBLES.Every + 0.01)).toBe(3)
	end)

	it("has none before the training starts", function()
		expect(BubbleRules.numberAt(FROM, FROM - 100)).toBe(0)
	end)
end)

describe("BubbleRules.ageAt", function()
	it("counts from when the bubble came out, and forgets it once its time is up", function()
		local out = FROM + 2 * BUBBLES.Every
		expect(BubbleRules.ageAt(FROM, out)).toBeCloseTo(0)
		expect(BubbleRules.ageAt(FROM, out + 1)).toBeCloseTo(1)
		expect(BubbleRules.ageAt(FROM, out + BUBBLES.Seconds)).toBeNil()
		expect(BubbleRules.ageAt(FROM, FROM + 1)).toBeNil()
	end)
end)

describe("BubbleRules.gain", function()
	it("gives whole Speed, never more than Share of what is trained in Every seconds", function()
		for level, row in Treadmill.Levels do
			local rate = row.SpeedPerSecond
			local training = { speed = 0, at = FROM, rate = rate, boostedUntil = 0 }
			local gain = BubbleRules.gain(training, FROM, level - 1)
			expect({ level, gain % 1 }).toEqual({ level, 0 })
			expect(gain).toBeGreaterThanOrEqual(1)
			expect(gain).toBeLessThanOrEqual(0.15 * rate * BUBBLES.Every)
		end
	end)

	it(
		"gives less on the first two treadmills, so that nobody rebirths before their time",
		function()
			local gains = {}
			for level = 0, 3 do
				local rate = Treadmill.Levels[level + 1].SpeedPerSecond
				local training = { speed = 0, at = FROM, rate = rate, boostedUntil = 0 }
				table.insert(gains, BubbleRules.gain(training, FROM, level))
			end
			expect(gains).toEqual({ 1, 3, 12, 18 })
		end
	)

	it("grows with the Energy Drink while it lasts", function()
		local training = { speed = 0, at = FROM, rate = 20, boostedUntil = FROM + 10 }
		local plain = BubbleRules.gain(training, FROM + 10, 2)
		expect(BubbleRules.gain(training, FROM + 9, 2)).toBe(2 * plain)
	end)
end)
