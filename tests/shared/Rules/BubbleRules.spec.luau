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
-- The first golden one.
local GOLDEN = BUBBLES.GoldenEvery
-- The longest a player trains with nothing out of the ordinary to see, in seconds (spec 012, AZ).
local MOST_QUIET = 40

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

describe("BubbleRules.isGolden", function()
	it(
		"is one of every GoldenEvery, the last of them, and never keeps the player waiting",
		function()
			local golden = {}
			for number = 0, 2 * GOLDEN do
				if BubbleRules.isGolden(number) then
					table.insert(golden, number)
				end
			end
			expect(golden).toEqual({ GOLDEN, 2 * GOLDEN })
			expect(GOLDEN * BUBBLES.Every).toBeLessThanOrEqual(MOST_QUIET)
		end
	)
end)

describe("BubbleRules.gain", function()
	-- What bubbles `from` to `to` of a treadmill that trains `rate` per second give, all of them popped.
	local function sum(rate: number, from: number, to: number): number
		local training = { speed = 0, at = FROM, rate = rate, boostedUntil = 0 }
		local all = 0
		for number = from, to do
			all += BubbleRules.gain(training, FROM, number)
		end
		return all
	end

	it("gives whole Speed, and all of them never more than 15 % of what is trained", function()
		for level, row in Treadmill.Levels do
			local rate = row.SpeedPerSecond
			expect({ level, sum(rate, 1, 1) % 1 }).toEqual({ level, 0 })
			expect(sum(rate, 1, 1)).toBeGreaterThanOrEqual(1)
			-- Whoever gets off after any of them, and on again, gains no more either.
			for last = 1, 2 * GOLDEN do
				local trained = rate * BUBBLES.Every * last
				expect(sum(rate, 1, last)).toBeLessThanOrEqual(0.15 * trained)
			end
		end
	end)

	it("gives about three times as much with a golden one", function()
		for level, row in Treadmill.Levels do
			local rate = row.SpeedPerSecond
			local plain, golden = sum(rate, 1, 1), sum(rate, GOLDEN, GOLDEN)
			local isMore = golden >= 2.8 * plain
			expect({ level, plain, golden, isMore }).toEqual({ level, plain, golden, true })
		end
	end)

	it("says what popping them all gives per second", function()
		local training = { speed = 0, at = FROM, rate = 20, boostedUntil = 0 }
		local whole = sum(20, 1, GOLDEN) / (GOLDEN * BUBBLES.Every)
		expect(BubbleRules.perSecond(training, FROM)).toBeCloseTo(whole)
	end)

	it("grows with the Energy Drink while it lasts", function()
		local training = { speed = 0, at = FROM, rate = 20, boostedUntil = FROM + 10 }
		for _, number in { 1, GOLDEN } do
			local plain = BubbleRules.gain(training, FROM + 10, number)
			expect(BubbleRules.gain(training, FROM + 9, number)).toBe(2 * plain)
		end
	end)
end)
