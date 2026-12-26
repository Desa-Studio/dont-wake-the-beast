--!strict
-- Tests for ProfileRules.migrate: how a profile saved by each older version reaches version 13
-- (decision D97) and keeps everything it had. The step from version 4 is in ProfileRulesV5.spec and
-- the one from version 5 in ProfileRulesV6.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local profileV1 = require(ReplicatedStorage.Tests.fixtures.ProfileV1)
local profileV2 = require(ReplicatedStorage.Tests.fixtures.ProfileV2)
local profileV3 = require(ReplicatedStorage.Tests.fixtures.ProfileV3)
local profileNow = require(ReplicatedStorage.Tests.fixtures.ProfileV13)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The goals of spec 009 of who did none.
local NO_TALLY = { big = {}, giant = false, errands = 0, count = 0 }

describe("ProfileRules.migrate from the current version", function()
	it("returns a profile of this version as it was saved, in the same table", function()
		local saved = profileNow()

		local profile = ProfileRules.migrate(saved)

		expect(profile).toBe(saved)
		expect(profile).toEqual(profileNow())
	end)
end)

describe("ProfileRules.migrate from version 3", function()
	it("migrates a version 3 profile to version 13 and keeps everything it had", function()
		local profile = ProfileRules.migrate(profileV3())

		expect(profile.version).toBe(13)
		expect(profile.speed).toBe(1234.5)
		expect(profile.rebirths).toBe(1)
		expect(profile.drinkUntil).toBe(1765501500)
		expect(profile.beasts).toEqual(profileV3().beasts)
		expect(profile.biomes).toEqual({})
		expect(profile.cartBroken).toBe(false)
		-- Every field of version 3 is still there, as it was: only the version and the new ones differ.
		local expected = profileV3()
		expected.version, expected.goalTally = 13, NO_TALLY
		expected.biomes = {}
		expected.cartBroken = false
		expected.speedStep = 0
		expected.secondChances = 0
		expected.tutorialStep = 7
		expected.purchaseIds = {}
		expected.collection = { meadow_common = { Normal = true, Golden = true } }
		expected.settings = { sound = true, music = true, effects = "Auto", pajamas = true }
		expected.goalsDone, expected.collectionClaimed, expected.collectionDue = 0, {}, {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0
		expect(profile).toEqual(expected)
	end)

	it("keeps a version 4 field that a version 3 profile already had", function()
		local saved = profileV3()
		saved.biomes = { "Swamp" }
		saved.cartBroken = true

		local profile = ProfileRules.migrate(saved)

		expect(profile.biomes).toEqual({ "Swamp" })
		expect(profile.cartBroken).toBe(true)
	end)

	it("changes nothing when it runs again on what it made", function()
		local once = ProfileRules.migrate(profileV3())
		local again = table.clone(once)
		again.version = 3

		expect((ProfileRules.migrate(again))).toEqual((ProfileRules.migrate(profileV3())))
	end)
end)

describe("ProfileRules.migrate from version 2", function()
	it("migrates a version 2 profile to version 13 and keeps everything it had", function()
		local profile = ProfileRules.migrate(profileV2())

		expect(profile.version).toBe(13)
		expect(profile.coins).toBe(250)
		expect(profile.uncollected).toBe(37.5)
		expect(profile.settledAt).toBe(1765501200)
		expect(profile.upgrades.Pen).toBe(1)
		expect(profile.upgrades.Feeder).toBe(2)
		-- Every field of version 2 is still there, as it was: only the version and the new ones differ.
		local expected = profileV2()
		expected.version, expected.goalTally = 13, NO_TALLY
		expected.speed = 0
		expected.rebirths, expected.drinkUntil = 0, 0
		expected.biomes, expected.cartBroken = {}, false
		expected.speedStep = 0
		expected.secondChances = 0
		expected.tutorialStep = 7
		expected.purchaseIds = {}
		expected.collection = { meadow_common = { Normal = true, Golden = true } }
		expected.settings = { sound = true, music = true, effects = "Auto", pajamas = true }
		expected.goalsDone, expected.collectionClaimed, expected.collectionDue = 0, {}, {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0
		expect(profile).toEqual(expected)
	end)

	it("keeps a version 3 field that a version 2 profile already had", function()
		local saved = profileV2()
		saved.speed = 40
		saved.rebirths = 2
		saved.drinkUntil = 1765501500

		local profile = ProfileRules.migrate(saved)

		expect(profile.speed).toBe(40)
		expect(profile.rebirths).toBe(2)
		expect(profile.drinkUntil).toBe(1765501500)
	end)

	it("changes nothing when it runs again on what it made", function()
		local once = ProfileRules.migrate(profileV2())
		local again = table.clone(once)
		again.version = 2

		expect((ProfileRules.migrate(again))).toEqual((ProfileRules.migrate(profileV2())))
	end)
end)

describe("ProfileRules.migrate from version 1", function()
	it("migrates a version 1 profile straight to version 13", function()
		local profile = ProfileRules.migrate(profileV1())

		expect(profile.version).toBe(13)
		expect(profile.speed).toBe(0)
		expect(profile.rebirths).toBe(0)
		expect(profile.drinkUntil).toBe(0)
		expect(profile.biomes).toEqual({})
		expect(profile.cartBroken).toBe(false)
		expect(profile.beasts).toEqual(profileV1().beasts)
		expect(profile.collection).toEqual({ meadow_common = { Normal = true, Golden = true } })
		expect(profile.collectionClaimed).toEqual({})
		expect(profile.settings).toEqual({
			sound = true,
			music = true,
			effects = "Auto",
			pajamas = true,
		})
		expect(profile.speedStep).toBe(0)
		expect(profile.secondChances).toBe(0)
		expect(profile.tutorialStep).toBe(7)
		expect(profile.purchaseIds).toEqual({})
		expect(profile.coins).toBe(0)
		expect(profile.uncollected).toBe(0)
		expect(profile.settledAt).toBe(0)
		expect(profile.upgrades).toEqual({
			Pen = 0,
			Feeder = 0,
			CalmKit = 0,
			SoftGrip = 0,
			Cage = 0,
			Suspension = 0,
		})
	end)

	it("keeps a version 2 field that a version 1 profile already had", function()
		local saved = profileV1()
		saved.coins = 50

		local profile = ProfileRules.migrate(saved)

		expect(profile.coins).toBe(50)
	end)
end)
