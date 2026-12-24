--!strict
-- Tests for LeaderboardRules: the score of a Speed is always a number the store and the list take.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Leaderboard)
local LeaderboardRules = require(ReplicatedStorage.Shared.Rules.LeaderboardRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("LeaderboardRules.score", function()
	it("drops the part of a Speed that is not whole", function()
		expect(LeaderboardRules.score(0)).toBe(0)
		expect(LeaderboardRules.score(12.99)).toBe(12)
		expect(LeaderboardRules.score(4867123456.5)).toBe(4867123456)
	end)

	it("stops at the highest score", function()
		expect(LeaderboardRules.score(1e300)).toBe(Config.MaxScore)
	end)

	it("gives 0 for what is no Speed", function()
		for _, broken in { -5, 0 / 0, math.huge, -math.huge } do
			expect(LeaderboardRules.score(broken)).toBe(0)
		end
	end)
end)
