--!strict
-- Tests for HelpRules: what helping another player pays, and when it does not (spec 009, B).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Help = require(ReplicatedStorage.Shared.Config.Help)
local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local ANA, BEN, CAM, DAN = 1, 2, 3, 4

describe("HelpRules.coins", function()
	it("is what the pen makes in ten seconds, whole", function()
		expect(HelpRules.coins(12.38)).toBe(123)
	end)

	it("is twenty coins for a pen that makes little or nothing", function()
		expect({ HelpRules.coins(0), HelpRules.coins(1.9) }).toEqual({ 20, 20 })
	end)
end)

describe("HelpRules.isPaid", function()
	it("pays the first help, and the same player again five minutes later", function()
		local paid: { HelpRules.Paid } = { { to = ANA, at = 100 } }
		expect({
			HelpRules.isPaid({}, ANA, 100),
			HelpRules.isPaid(paid, ANA, 100 + Help.SamePersonSeconds - 1),
			HelpRules.isPaid(paid, ANA, 100 + Help.SamePersonSeconds),
			HelpRules.isPaid(paid, BEN, 101),
		}).toEqual({ true, false, true, true })
	end)

	it("pays three times in ten minutes, whoever they are", function()
		local paid: { HelpRules.Paid } =
			{ { to = ANA, at = 100 }, { to = BEN, at = 150 }, { to = CAM, at = 200 } }
		expect({
			HelpRules.isPaid(paid, DAN, 100 + Help.WindowSeconds - 1),
			HelpRules.isPaid(paid, DAN, 100 + Help.WindowSeconds),
		}).toEqual({ false, true })
	end)
end)

describe("HelpRules.reach", function()
	it("is what they run in KeepSeconds, no less than KeepStuds and never out of sight", function()
		expect({
			HelpRules.reach(0),
			HelpRules.reach(35),
			HelpRules.reach(1e6),
		}).toEqual({ Help.KeepStuds, 35 * Help.KeepSeconds, Help.SeeStuds })
	end)
end)

describe("HelpRules.isQuiet", function()
	it("is after MissesAllowed close together, until MissesSeconds after the last", function()
		local misses: { number } = {}
		for number = 1, Help.MissesAllowed do
			expect(HelpRules.isQuiet(misses, 100 + number)).toBe(false)
			misses = HelpRules.withMiss(misses, 100 + number)
		end
		local last = 100 + Help.MissesAllowed
		expect({
			HelpRules.isQuiet(misses, last),
			HelpRules.isQuiet(misses, last + Help.MissesSeconds - 1),
			HelpRules.isQuiet(misses, last + Help.MissesSeconds),
		}).toEqual({ true, true, false })
	end)

	it("is MissesSeconds after the last one, however far it was from the others", function()
		local misses: { number } = {}
		for _, at in { 0, 1, 2, 25, 50 } do
			misses = HelpRules.withMiss(misses, at)
		end
		expect(HelpRules.isQuiet(misses, 51)).toBe(true)
		expect(HelpRules.isQuiet(misses, 50 + Help.MissesSeconds)).toBe(false)
	end)

	it("is not for those far apart, of which it keeps the last ones", function()
		local misses: { number } = {}
		for number = 1, Help.MissesAllowed + 2 do
			misses = HelpRules.withMiss(misses, number * Help.MissesSeconds)
		end
		expect(#misses).toBe(Help.MissesAllowed)
		expect(HelpRules.isQuiet(misses, misses[#misses])).toBe(false)
	end)
end)

describe("HelpRules.isNews", function()
	it("is once in a minute, whoever they are", function()
		local told: { HelpRules.Told } = { { helper = ANA, carrier = BEN, at = 100 } }
		expect({
			HelpRules.isNews({}, CAM, DAN, 100),
			HelpRules.isNews(told, CAM, DAN, 100 + Help.NewsSeconds - 1),
			HelpRules.isNews(told, CAM, DAN, 100 + Help.NewsSeconds),
		}).toEqual({ true, false, true })
	end)

	it("is once in ten minutes for the same two, whoever saves", function()
		local told: { HelpRules.Told } = { { helper = ANA, carrier = BEN, at = 100 } }
		local before, after = 100 + Help.NewsAgainSeconds - 1, 100 + Help.NewsAgainSeconds
		expect({
			HelpRules.isNews(told, ANA, BEN, before),
			HelpRules.isNews(told, BEN, ANA, before),
			HelpRules.isNews(told, BEN, CAM, before),
			HelpRules.isNews(told, ANA, BEN, after),
		}).toEqual({ false, false, true, true })
	end)
end)

describe("HelpRules.recent", function()
	it("keeps only what still counts", function()
		local paid: { HelpRules.Paid } = { { to = ANA, at = 100 }, { to = BEN, at = 150 } }
		expect(HelpRules.recent(paid, 100 + Help.WindowSeconds)).toEqual({ { to = BEN, at = 150 } })
	end)
end)
