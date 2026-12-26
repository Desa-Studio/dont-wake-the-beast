--!strict
-- Tests for ProfileRules: what a new profile holds and how a saved one reaches the current version.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local profileV1 = require(ReplicatedStorage.Tests.fixtures.ProfileV1)
local profileV4 = require(ReplicatedStorage.Tests.fixtures.ProfileV4)
local profileV5 = require(ReplicatedStorage.Tests.fixtures.ProfileV5)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("ProfileRules.template", function()
	it(
		"template is version 13 with nothing bought, nothing collected and the tutorial to do",
		function()
			expect(ProfileRules.CURRENT_VERSION).toBe(13)
			expect(ProfileRules.template()).toEqual({
				version = 13,
				createdAt = 0,
				beasts = {},
				coins = 0,
				uncollected = 0,
				settledAt = 0,
				upgrades = {
					Pen = 0,
					Feeder = 0,
					CalmKit = 0,
					SoftGrip = 0,
					Cage = 0,
					Suspension = 0,
				},
				speed = 0,
				rebirths = 0,
				drinkUntil = 0,
				biomes = {},
				cartBroken = false,
				speedStep = 0,
				secondChances = 0,
				tutorialStep = 0,
				purchaseIds = {},
				collection = {},
				collectionClaimed = {},
				settings = { sound = true, music = true, effects = "Auto", pajamas = true },
				goalsDone = 0,
				collectionDue = {},
				codes = {},
				referrals = 0,
				wasReferred = false,
				companion = "",
				goalTally = { big = {}, giant = false, errands = 0, count = 0 },
				peddler = { visit = 0, shelves = {} },
				dreamsDone = 0,
			})
		end
	)
end)

describe("ProfileRules.template twice", function()
	it(
		"returns a new table on every call, so one profile never shares beasts with another",
		function()
			local first = ProfileRules.template()
			table.insert(first.beasts, { species = "meadow_common" })

			expect(ProfileRules.template().beasts).toEqual({})
		end
	)
end)

describe("ProfileRules.migrate", function()
	it("migrate fills missing fields and keeps existing beasts", function()
		local saved = profileV4()
		saved.createdAt = nil

		local profile = ProfileRules.migrate(saved)

		expect(profile.createdAt).toBe(0)
		expect(profile.version).toBe(13)
		expect(profile.beasts).toEqual(profileV4().beasts)
	end)

	it("migrate throws on a version newer than CURRENT_VERSION", function()
		local saved = profileV1()
		saved.version = ProfileRules.CURRENT_VERSION + 1
		saved.fromTheFuture = true

		expect(function()
			ProfileRules.migrate(saved)
		end).toThrow("newer")
		-- Refused before anything was touched: the newer server that wrote it finds it as it left it.
		local untouched = profileV1()
		untouched.version = ProfileRules.CURRENT_VERSION + 1
		untouched.fromTheFuture = true
		expect(saved).toEqual(untouched)
	end)

	it("throws on a version that has no migration to the next one", function()
		local saved = profileV1()
		saved.version = 0

		expect(function()
			ProfileRules.migrate(saved)
		end).toThrow("no migration from version 0")
	end)
end)

describe("ProfileRules.migrate with data it cannot read", function()
	it("throws when the version is missing", function()
		local saved = profileV1()
		saved.version = nil

		expect(function()
			ProfileRules.migrate(saved)
		end).toThrow("version")
	end)

	it("throws when the version is not a whole number", function()
		-- Reason: the list mixes the types a broken save could hold in `version`.
		for _, version in { "1" :: any, 1.5, 0 / 0 } do
			local saved = profileV1()
			saved.version = version

			expect(function()
				ProfileRules.migrate(saved)
			end).toThrow("version")
		end
	end)

	it("throws when what was saved is not a table", function()
		expect(function()
			ProfileRules.migrate("profile")
		end).toThrow("not a table")
	end)

	it("throws when a field holds another type than the template's", function()
		local saved = profileV1()
		saved.beasts = "none"

		expect(function()
			ProfileRules.migrate(saved)
		end).toThrow("beasts")
	end)
end)

describe("ProfileRules.migrate when it fails halfway", function()
	-- Returns a saved profile that lacks the field `missing` and holds a string in `wrong`.
	local function unreadable(missing: string, wrong: string)
		local saved = profileV1()
		saved[missing] = nil
		saved[wrong] = "not what the template holds"
		return saved
	end

	it("leaves the table as it came when a field of another type stops it", function()
		-- The fields are checked in no promised order, so each case has the bad field after the
		-- missing one in one of the two orders: filling the missing one first is what must not stay.
		local cases = { { "createdAt", "beasts" }, { "beasts", "createdAt" } }
		for _, case in cases do
			local saved = unreadable(case[1], case[2])

			expect(function()
				ProfileRules.migrate(saved)
			end).toThrow(case[2])
			expect(saved).toEqual(unreadable(case[1], case[2]))
		end
	end)

	it("leaves the table as it came when a migration throws after changing it", function()
		local saved = profileV5()
		local migrations: ProfileRules.Migrations = {
			[5] = function(old)
				old.beasts[1].species = "converted"
				old.pens = {}
				error("unexpected data in the second beast")
			end,
			[6] = function() end,
			[7] = function() end,
			[8] = function() end,
			[9] = function() end,
			[10] = function() end,
			[11] = function() end,
			[12] = function() end,
		}

		expect(function()
			ProfileRules.migrate(saved, migrations)
		end).toThrow("unexpected data in the second beast")
		-- Still version 5 and with nothing converted: the next load runs the step from the start.
		expect(saved).toEqual(profileV5())
	end)
end)

describe("ProfileRules.migrate with a migration to run", function()
	it("returns what the migration made, in the table it was given", function()
		local saved = profileV5()
		saved.legacyCoins = 12
		local migrations: ProfileRules.Migrations = {
			[5] = function(old)
				old.legacyCoins = nil
				old.beasts = { old.beasts[2] }
			end,
			[6] = function() end,
			[7] = function() end,
			[8] = function() end,
			[9] = function() end,
			[10] = function() end,
			[11] = function() end,
			[12] = function() end,
		}

		local profile = ProfileRules.migrate(saved, migrations)

		-- The same table, because it is the one the store saves; a field the step dropped is gone.
		expect(profile).toBe(saved)
		-- The fields of the later versions that the steps did not set come from the template.
		local expected = ProfileRules.template()
		expected.createdAt = 1765497600
		expected.beasts = { { species = "meadow_common", mutation = "Golden" } }
		expected.coins = 250
		expected.uncollected = 37.5
		expected.settledAt = 1765501200
		expected.upgrades.Pen = 1
		expected.upgrades.Feeder = 2
		expected.speed = 1234.5
		expected.rebirths = 1
		expected.drinkUntil = 1765501500
		expected.biomes = { "Swamp" }
		expected.cartBroken = true
		expected.speedStep = 1
		expected.secondChances = 1
		expected.tutorialStep = 6
		expected.purchaseIds = { "receipt-1", "receipt-2" }
		expect(saved).toEqual(expected)
	end)
end)

describe("ProfileRules.markCreated", function()
	it("sets createdAt on a profile that does not have it yet", function()
		local profile = ProfileRules.template()

		ProfileRules.markCreated(profile, 1765497600)

		expect(profile.createdAt).toBe(1765497600)
	end)

	it("gives who never played the Second Chances of Config/Trip", function()
		local profile = ProfileRules.template()
		expect({ profile.secondChances, profile.freeChance }).toEqual({ 0 })

		ProfileRules.markCreated(profile, 1765497600)
		ProfileRules.markCreated(profile, 1765497600)

		local free = Trip.FreeSecondChances
		expect(profile.secondChances).toBe(free)
		expect(profile.freeChance == true).toBe(free > 0)
		expect(ProfileRules.validate(profile)).toEqual({})
	end)

	it("gives nothing to who played before", function()
		local profile = ProfileRules.migrate(profileV1())
		ProfileRules.markCreated(profile, 1800000000)
		expect({ profile.secondChances, profile.freeChance }).toEqual({ 0 })
	end)

	it("keeps the createdAt a profile already has", function()
		local profile = ProfileRules.migrate(profileV1())

		ProfileRules.markCreated(profile, 1800000000)

		expect(profile.createdAt).toBe(1765497600)
	end)
end)
