--!strict
-- Tests for version 7 of the profile (spec 006): how many goals the player collected. A broken count goes
-- back to 0 and never keeps a player out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV6 = require(ReplicatedStorage.Tests.fixtures.ProfileV6)
local profileV7 = require(ReplicatedStorage.Tests.fixtures.ProfileV7)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- What the profile of version 7 becomes today.
local function profileNow(): any
	local profile = profileV7()
	profile.version, profile.settings.pajamas = 13, true
	profile.tutorialStep = 7
	profile.collectionDue = {}
	profile.codes, profile.referrals, profile.wasReferred, profile.companion = {}, 0, false, ""
	profile.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
	profile.peddler, profile.dreamsDone = { visit = 0, shelves = {} }, 0
	return profile
end

describe("ProfileRules.migrate from version 6", function()
	it("brings everything of a version 6 profile and starts at the first goal", function()
		local expected = profileV6()
		expected.version, expected.settings.pajamas = 13, true
		expected.tutorialStep = 7
		expected.goalsDone = 0
		expected.collectionDue = {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0

		local profile, mended = ProfileRules.migrate(profileV6())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("changes nothing when it runs twice", function()
		local once = profileV7()
		once.version = 6

		expect((ProfileRules.migrate(once))).toEqual(profileNow())
	end)
end)

describe("ProfileRules.migrate from version 7", function()
	it("brings everything of a version 7 profile, with nothing to mend", function()
		local profile, mended = ProfileRules.migrate(profileV7())

		expect(profile).toEqual(profileNow())
		expect(mended).toEqual({})
	end)

	it("mends a broken count and lets the player in", function()
		-- Reason: the cases mix the types a broken save could hold.
		for _, value in { "three", -1, 2.5, 0 / 0, math.huge, {} } :: { any } do
			local saved = profileV7()
			saved.goalsDone = value

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile.goalsDone).toBe(0)
			expect(mended).toEqual({ "goalsDone" })
			expect(profile.coins).toBe(profileV7().coins)
		end
	end)

	it("keeps the count of a version with more goals", function()
		local saved = profileV7()
		saved.goalsDone = 99

		expect(ProfileRules.migrate(saved).goalsDone).toBe(99)
	end)
end)

describe("RebirthRules.apply with goals", function()
	it("keeps the goals done", function()
		local profile = ProfileRules.migrate(profileV7())
		profile.speed, profile.coins = 1e6, 1e9

		expect(RebirthRules.apply(profile, 1765000600).goalsDone).toBe(3)
	end)
end)
