--!strict
-- Tests for version 5 of the profile (decision D92): the fields of the shop and of the tutorial,
-- the step from version 4 and what a rebirth keeps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV4 = require(ReplicatedStorage.Tests.fixtures.ProfileV4)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: saved data is plain tables, whatever the Profile type says today.
type Saved = { [string]: any }

-- A version 4 profile of a player who joined and did nothing.
local function unplayed(): Saved
	local saved = profileV4()
	saved.beasts = {}
	saved.coins = 0
	saved.uncollected = 0
	saved.upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
	saved.speed = 0
	saved.rebirths = 0
	saved.drinkUntil = 0
	saved.biomes = {}
	saved.cartBroken = false
	return saved
end

describe("ProfileRules.migrate from version 4", function()
	it("brings a version 4 profile past version 5 with the fields it adds", function()
		local profile = ProfileRules.migrate(profileV4())

		local expected = profileV4()
		expected.version = 13
		expected.speedStep = 0
		expected.secondChances = 0
		expected.tutorialStep = 7
		expected.purchaseIds = {}
		expected.collection = { meadow_common = { Normal = true, Golden = true } }
		expected.collectionClaimed = {}
		expected.settings = { sound = true, music = true, effects = "Auto", pajamas = true }
		expected.goalsDone = 0
		expected.collectionDue = {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0
		expect(profile).toEqual(expected)
	end)

	it("counts a player who already played as done with the tutorial", function()
		local upgraded = unplayed().upgrades
		upgraded.SoftGrip = 1
		local played: { Saved } = {
			{ beasts = { { species = "meadow_common" } } },
			{ rebirths = 1 },
			{ speed = 5 },
			{ coins = 1 },
			{ uncollected = 1 },
			{ upgrades = upgraded },
		}
		for _, change in played do
			local saved = unplayed()
			for field, value in change do
				saved[field] = value
			end
			expect(ProfileRules.migrate(saved).tutorialStep).toBe(7)
		end
	end)
end)

describe("ProfileRules.migrate from version 4 with little played", function()
	it("counts a player whose only trace is a biome bought as having played", function()
		local saved = unplayed()
		saved.biomes = { "Swamp" }
		expect(ProfileRules.migrate(saved).tutorialStep).toBe(7)
	end)

	it("counts a player whose only trace is an Energy Drink as having played", function()
		local saved = unplayed()
		saved.drinkUntil = 1765501500
		expect(ProfileRules.migrate(saved).tutorialStep).toBe(7)
	end)

	it("starts the tutorial for a profile that never played", function()
		expect(ProfileRules.migrate(unplayed()).tutorialStep).toBe(0)
	end)
end)

describe("ProfileRules.migrate from version 4 with fields already there", function()
	it("changes nothing when it runs twice", function()
		local saved = unplayed()
		saved.speedStep = 2
		saved.secondChances = 3
		saved.tutorialStep = 2
		saved.purchaseIds = { "a" }

		local once = ProfileRules.migrate(saved)
		expect({ once.speedStep, once.secondChances, once.tutorialStep }).toEqual({ 2, 3, 2 })
		expect(once.purchaseIds).toEqual({ "a" })

		local again = table.clone(once)
		again.version = 4
		expect((ProfileRules.migrate(again))).toEqual(once)
	end)

	it("reads a broken field without throwing on the way to the check that refuses it", function()
		local saved = unplayed()
		saved.coins = "many"

		expect(function()
			ProfileRules.migrate(saved)
		end).toThrow("coins")
		expect(saved.version).toBe(4)
	end)
end)

describe("RebirthRules.apply on a version 5 profile", function()
	it("keeps the shop fields through a rebirth", function()
		local profile = ProfileRules.template()
		profile.speed = Rebirth.Steps[1].Speed
		profile.coins = Rebirth.Steps[1].Coins
		profile.speedStep = 2
		profile.secondChances = 1
		profile.tutorialStep = 7
		profile.purchaseIds = { "a" }

		local reborn = RebirthRules.apply(profile, 1765501200)

		expect(reborn.rebirths).toBe(1)
		expect(reborn.speedStep).toBe(2)
		expect(reborn.secondChances).toBe(1)
		expect(reborn.tutorialStep).toBe(7)
		expect(reborn.purchaseIds).toEqual({ "a" })
	end)
end)
