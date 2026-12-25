--!strict
-- Tests for EconomyRules: what beasts and pens make, the coins on a pen as a function of time,
-- what an absence adds, what a collect moves and what a sale pays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local EconomyTypes = require(ReplicatedStorage.Shared.Types.Economy)

type PenEntry = EconomyTypes.PenEntry
type Uncollected = EconomyTypes.Uncollected

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local COMMON: PenEntry = { species = "meadow_common" }
local UNCOMMON_GOLDEN: PenEntry = { species = "meadow_uncommon", mutation = "Golden" }
local HOUR = 3600

local function uncollected(value: number, at: number, rate: number): Uncollected
	return { value = value, at = at, rate = rate }
end

describe("EconomyRules.beastRate and rate", function()
	it("a beast makes its species' coins per second, times its mutation", function()
		expect(EconomyRules.beastRate(COMMON)).toBe(1)
		expect(EconomyRules.beastRate({ species = "meadow_common", mutation = "Golden" })).toBe(2)
		expect(EconomyRules.beastRate({ species = "meadow_rare", mutation = "Shadow" })).toBe(64)
	end)

	it("refuses a species the registry does not know", function()
		expect(function()
			EconomyRules.beastRate({ species = "meadow_dragon" })
		end).toThrow("meadow_dragon")
	end)

	it("a pen makes the sum of its beasts, plus 10% per Feeder level, times the bonus", function()
		local pen = { COMMON, UNCOMMON_GOLDEN }

		expect(EconomyRules.rate(pen, 0, 1)).toBe(7)
		expect(EconomyRules.rate(pen, 2, 1)).toBeCloseTo(8.4, 6)
		expect(EconomyRules.rate(pen, 2, 2)).toBeCloseTo(16.8, 6)
		expect(EconomyRules.rate({}, 5, 1)).toBe(0)
	end)

	it("refuses a Feeder level out of range and a bonus of 0", function()
		for _, level in { 6, -1, 1.5 } do
			expect(function()
				EconomyRules.rate({ COMMON }, level, 1)
			end).toThrow("feederLevel")
		end
		expect(function()
			EconomyRules.rate({ COMMON }, 0, 0)
		end).toThrow("bonus")
	end)
end)

describe("EconomyRules.accrued and settle", function()
	it("accrues without a cap while the player is here", function()
		local state = uncollected(10, 100, 3)

		expect(EconomyRules.accrued(state, 110)).toBe(40)
		expect(EconomyRules.accrued(state, 100 + 3 * HOUR)).toBe(10 + 3 * 3 * HOUR)
		expect(EconomyRules.accrued(state, 90)).toBe(10)
	end)

	it("settles what accrued and moves the instant and the rate", function()
		local settled = EconomyRules.settle(uncollected(10, 100, 3), 110, 5)

		expect(settled).toEqual({ value = 40, at = 110, rate = 5 })
	end)

	it("never moves the instant back, so no second is counted twice", function()
		local state = uncollected(10, 100, 3)

		local settled = EconomyRules.settle(state, 90, 5)
		local coins, rest = EconomyRules.collect(state, 90)

		expect(settled).toEqual({ value = 10, at = 100, rate = 5 })
		expect(coins).toBe(10)
		expect(rest).toEqual({ value = 0, at = 100, rate = 3 })
	end)
end)

describe("EconomyRules.offline", function()
	it("counts 10 minutes away with 3 Commons as 1,800 coins (E08)", function()
		expect(EconomyRules.offline(3, 400, 1000, 0, 1)).toBe(1800)
	end)

	it("counts at most 2 hours away", function()
		expect(EconomyRules.offline(1, 1000, 1000 + 3 * HOUR, 0, 1)).toBe(7200)
	end)

	it("counts nothing for a clock that went back, or a profile never settled", function()
		expect(EconomyRules.offline(3, 1000, 900, 0, 1)).toBe(0)
		expect(EconomyRules.offline(3, 0, 5000, 0, 1)).toBe(0)
	end)
end)

describe("EconomyRules.offline and the next rebirth", function()
	-- What two hours away pay a pen that makes `rate` coins per second, after `rebirths`.
	local function twoHours(rate: number, rebirths: number, factor: number?): number
		return EconomyRules.offline(rate, 1000, 1000 + 2 * HOUR, rebirths, factor or 1)
	end

	it(
		"pays half of what the next rebirth costs at most, so that something is left to want",
		function()
			-- The second day of spec 012: 54.6 coins per second with one rebirth paid 393,120.
			expect(twoHours(54.6, 1)).toBe(75000)
			expect(twoHours(3, 0)).toBe(10000)
		end
	)

	it("pays three minutes of the pen at least, where that is more", function()
		expect(twoHours(2070, 2)).toBe(2070 * 180)
		-- Never for longer than they were away.
		expect(EconomyRules.offline(2070, 1000, 1060, 2, 1)).toBe(2070 * 60)
	end)

	it("pays who has a pass as many times more as it makes, the most included", function()
		expect(twoHours(2 * 54.6, 1, 2)).toBe(150000)
		expect(twoHours(2 * 2070, 2, 2)).toBe(2 * 2070 * 180)
	end)

	it("pays the two hours whole after the last rebirth, with nothing left to save for", function()
		expect(twoHours(1000, #Rebirth.Steps)).toBe(7200000)
	end)

	it("says the most it can pay, which is what a long absence pays", function()
		for _, rebirths in { 0, 1, 5, 9, #Rebirth.Steps } do
			for _, rate in { 1, 60, 5000, 300000 } do
				local most = EconomyRules.awayMost(rate, rebirths, 1)
				expect(most).toBe(EconomyRules.offline(rate, 1000, 1000 + 24 * HOUR, rebirths, 1))
			end
		end
		expect(EconomyRules.awayMost(0, 3, 1)).toBe(0)
	end)
end)

describe("EconomyRules with sizes", function()
	it("multiplies what a beast makes by its size", function()
		expect(EconomyRules.beastRate({ species = "meadow_rare", size = "Large" })).toBe(12)
		expect(EconomyRules.beastRate({ species = "meadow_common", size = "Small" })).toBe(0.8)
		local golden: PenEntry = { species = "meadow_rare", mutation = "Golden", size = "Large" }
		expect(EconomyRules.beastRate(golden)).toBe(24)
	end)

	it("sells every size for 60 s of its coins, without losing one to rounding", function()
		expect(EconomyRules.sellValue({ species = "meadow_common", size = "Small" })).toBe(48)
		expect(EconomyRules.sellValue({ species = "meadow_uncommon", size = "Small" })).toBe(144)
		expect(EconomyRules.sellValue({ species = "meadow_rare", size = "Large" })).toBe(720)
	end)

	it("takes two beasts for the same only with the same species, mutation and size", function()
		local golden: PenEntry = { species = "meadow_rare", mutation = "Golden", size = "Large" }
		expect(EconomyRules.sameEntry(golden, table.clone(golden))).toBe(true)
		expect(EconomyRules.sameEntry(COMMON, { species = "meadow_common" })).toBe(true)

		local others: { PenEntry } = {
			{ species = "meadow_epic", mutation = "Golden", size = "Large" },
			{ species = "meadow_rare", mutation = "Shadow", size = "Large" },
			{ species = "meadow_rare", mutation = "Golden", size = "Small" },
			{ species = "meadow_rare", mutation = "Golden" },
		}
		for _, other in others do
			expect(EconomyRules.sameEntry(golden, other)).toBe(false)
		end
	end)
end)

describe("EconomyRules.collect and sellValue", function()
	it("collects exactly 10,000 and leaves 0 (E16)", function()
		local coins, rest = EconomyRules.collect(uncollected(10000, 50, 0), 60)

		expect(coins).toBe(10000)
		expect(rest).toEqual({ value = 0, at = 60, rate = 0 })
	end)

	it("collects the whole coins and keeps the fraction on the pen", function()
		local coins, rest = EconomyRules.collect(uncollected(10.75, 0, 0), 0)

		expect(coins).toBe(10)
		expect(rest.value).toBe(0.75)
	end)

	it("sells a beast for 60 s of its own coins, without Feeder", function()
		expect(EconomyRules.sellValue(COMMON)).toBe(60)
		expect(EconomyRules.sellValue({ species = "meadow_rare", mutation = "Crystal" })).toBe(1920)
	end)
end)

describe("EconomyRules states", function()
	it("returns new states and leaves the given one untouched", function()
		local given = table.freeze(uncollected(10, 100, 3))

		local settled = EconomyRules.settle(given, 110, 5)
		local _, rest = EconomyRules.collect(given, 110)

		expect(given).toEqual({ value = 10, at = 100, rate = 3 })
		expect(settled).never.toBe(given)
		expect(rest).never.toBe(given)
		expect(table.isfrozen(settled)).toBe(true)
		expect(table.isfrozen(rest)).toBe(true)
	end)
end)
