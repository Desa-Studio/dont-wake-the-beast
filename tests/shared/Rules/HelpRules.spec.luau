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

describe("HelpRules.pausedUntil", function()
	it("is PauseSeconds after the last of CutsAllowed close together", function()
		local cuts: { number } = {}
		for number = 1, Help.CutsAllowed do
			expect(HelpRules.pausedUntil(cuts, 100 + number)).toBeNil()
			cuts = HelpRules.withCut(cuts, 100 + number)
		end
		local last = 100 + Help.CutsAllowed
		expect({
			HelpRules.pausedUntil(cuts, last),
			HelpRules.pausedUntil(cuts, last + Help.PauseSeconds) or "none",
			HelpRules.isCutOver(cuts, last + Help.PauseSeconds),
		}).toEqual({ last + Help.PauseSeconds, "none", true } :: { any })
	end)

	it("is nothing for cuts far apart, of which it keeps the last ones", function()
		local cuts: { number } = {}
		for number = 1, Help.CutsAllowed + 2 do
			cuts = HelpRules.withCut(cuts, number * Help.CutsSeconds)
		end
		expect(#cuts).toBe(Help.CutsAllowed)
		expect(HelpRules.pausedUntil(cuts, cuts[#cuts])).toBeNil()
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
