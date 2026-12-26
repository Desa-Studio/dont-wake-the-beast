--!strict
-- Tests for version 6 of the profile (decision D97): the collection, its rewards, the settings and
-- the size of each beast. What comes broken in those four is mended and never keeps a player out;
-- coins, beasts and purchases stay strict.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local profileV5 = require(ReplicatedStorage.Tests.fixtures.ProfileV5)
local profileNow = require(ReplicatedStorage.Tests.fixtures.ProfileV13)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: saved data is plain tables, whatever the Profile type says today.
type Saved = { [string]: any }

local DEFAULTS = { sound = true, music = true, effects = "Auto", pajamas = true }
-- What the beasts of ProfileV5 leave in the collection.
local FROM_V5 = { meadow_common = { Normal = true, Golden = true } }

-- The fixture of the current version with `value` in `field`.
local function broken(field: string, value: unknown): Saved
	local saved = profileNow()
	saved[field] = value
	return saved
end

-- Expects `saved`, broken in `field` alone, to load with `mended` there and all the rest as it was.
local function expectMended(field: string, saved: Saved, mended: unknown)
	local profile = ProfileRules.migrate(saved)
	expect(profile).toEqual(broken(field, mended))
end

-- The goals of spec 009 of who did none.
local NO_TALLY = { big = {}, giant = false, errands = 0, count = 0 }

describe("ProfileRules.migrate from version 5", function()
	it("brings a version 5 profile past version 6", function()
		local expected = profileV5()
		expected.version, expected.goalTally, expected.tutorialStep = 13, NO_TALLY, 7
		expected.collection, expected.settings = FROM_V5, DEFAULTS
		expected.goalsDone, expected.collectionClaimed, expected.collectionDue = 0, {}, {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0

		local profile, mended = ProfileRules.migrate(profileV5())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("fills the collection from the beasts in the pen", function()
		local saved = profileV5()
		saved.beasts = {
			{ species = "meadow_common" },
			{ species = "meadow_common" },
			{ species = "meadow_common", mutation = "Golden" },
			{ species = "swamp_rare" },
		}

		expect(ProfileRules.migrate(saved).collection).toEqual({
			meadow_common = { Normal = true, Golden = true },
			swamp_rare = { Normal = true },
		})
	end)

	it("takes a full pen of thirty", function()
		local species = { "meadow_common", "meadow_rare", "swamp_epic" }
		local saved, beasts = profileV5(), {}
		for index = 1, 30 do
			table.insert(beasts, { species = species[index % 3 + 1] })
		end
		saved.beasts = beasts

		local profile = ProfileRules.migrate(saved)

		expect(#profile.beasts).toBe(30)
		expect(profile.beasts[30].species).toBe("meadow_common")
		expect(profile.collection).toEqual({
			meadow_common = { Normal = true },
			meadow_rare = { Normal = true },
			swamp_epic = { Normal = true },
		})
	end)
end)

describe("ProfileRules.migrate from version 5 with odd data", function()
	it("changes nothing when it runs twice", function()
		local once = profileNow()
		once.version = 5

		expect((ProfileRules.migrate(once))).toEqual(profileNow())
	end)

	it("names a broken beast instead of failing on it while it fills the collection", function()
		-- Reason: the cases mix the types a broken save could hold.
		local cases: { any } = {
			{ beast = "x", says = "not a beast" },
			{ beast = { mutation = "Golden" }, says = "no species" },
			{ beast = { species = 7 }, says = "no species" },
			{ beast = { species = "meadow_common", mutation = 7 }, says = "unknown mutation" },
			{ beast = { species = "meadow_common", mutation = {} }, says = "unknown mutation" },
		}
		for _, case in cases do
			local saved = profileV5()
			saved.beasts[2] = case.beast

			expect(function()
				ProfileRules.migrate(saved)
			end).toThrow(case.says)
			expect(saved.version).toBe(5)
		end
	end)
end)

describe("ProfileRules.migrate from the current version", function()
	it("returns a profile of this version as it was saved, with nothing to mend", function()
		local profile, mended = ProfileRules.migrate(profileNow())

		expect(profile).toEqual(profileNow())
		expect(mended).toEqual({})
	end)

	it("lets in a profile that noted a species the game no longer has", function()
		local saved = profileNow()
		saved.collection.meadow_dragon = { Normal = true, Rainbow = true }
		local expected = table.clone(saved.collection)

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.collection).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("fills a setting that is missing without calling it broken", function()
		local profile, mended = ProfileRules.migrate(broken("settings", { music = false }))

		expect(profile.settings).toEqual({
			sound = true,
			music = false,
			effects = "Auto",
			pajamas = true,
		})
		expect(mended).toEqual({})
	end)
end)

describe("ProfileRules.migrate in a world with more biomes", function()
	it("keeps all of a player who had Canyon and gives them neither Frost nor Volcano", function()
		-- The names are what a profile keeps, so two more biomes ask for no new version (D33 of spec 003).
		local saved = broken("biomes", { "Swamp", "Canyon" })
		saved.collection.canyon_epic = { Golden = true }
		saved.collectionClaimed = { Meadow = true, Swamp = true, Canyon = true }
		local expected = broken("biomes", { "Swamp", "Canyon" })
		expected.collection = table.clone(saved.collection)
		expected.collectionClaimed = table.clone(saved.collectionClaimed)

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
		expect(ProfileRules.validate(profile)).toEqual({})
		local open = {}
		for _, biome in WorldLayout.biomes() do
			open[biome] = BiomeRules.isOpen(profile.biomes, biome, WorldLayout.biomes())
		end
		expect(open).toEqual({
			Meadow = true,
			Swamp = true,
			Canyon = true,
			Frost = false,
			Volcano = false,
		})
	end)
end)

describe("ProfileRules.migrate with broken settings", function()
	it("mends settings that make no sense", function()
		local settings = { sound = false, music = "loud", effects = "Ultra", pajamas = true }

		expectMended(
			"settings",
			broken("settings", settings),
			{ sound = false, music = true, effects = "Auto", pajamas = true }
		)
	end)

	it("lets in a player whose settings are not a table", function()
		-- Reason: the cases mix the types a broken save could hold.
		for _, settings in { "x", 5, false } :: { any } do
			expectMended("settings", broken("settings", settings), DEFAULTS)
		end
	end)

	it("drops from the settings what has no name, and says so", function()
		-- A table that mixes a list with named fields never saves.
		local cases = {
			{ settings = { true }, keeps = DEFAULTS },
			{
				settings = {
					[1] = "x",
					sound = false,
					music = true,
					effects = "Low",
					pajamas = true,
				},
				keeps = { sound = false, music = true, effects = "Low", pajamas = true },
			},
		} :: { any }
		for _, case in cases do
			local profile, mended = ProfileRules.migrate(broken("settings", case.settings))

			expect(profile).toEqual(broken("settings", case.keeps))
			expect(mended).toEqual({ "settings.1" })
		end
	end)
end)

describe("ProfileRules.migrate with a broken collection", function()
	it("lets in a player whose collection is not a table", function()
		for _, field in { "collection", "collectionClaimed" } do
			-- Reason: the cases mix the types a broken save could hold.
			for _, value in { 5, "x", true } :: { any } do
				expectMended(field, broken(field, value), {})
			end
		end
	end)

	it("drops only the broken entry of a collection", function()
		local collection = { meadow_common = true, meadow_rare = { Normal = true } }

		expectMended(
			"collection",
			broken("collection", collection),
			{ meadow_rare = { Normal = true } }
		)
	end)

	it("drops only the broken form of a species, and the species once it has none", function()
		-- Reason: the forms mix the types a broken save could hold.
		local collection: { [any]: any } = {
			meadow_common = { Normal = true, Golden = 1, Shadow = false },
			meadow_rare = { Normal = "yes" },
			swamp_rare = {},
			swamp_epic = { true },
		}

		expectMended(
			"collection",
			broken("collection", collection),
			{ meadow_common = { Normal = true } }
		)
	end)

	it("drops only the broken reward", function()
		-- Reason: the rewards mix the types a broken save could hold.
		local claimed: { [any]: any } = { Meadow = true, Swamp = 1, Canyon = false }

		expectMended("collectionClaimed", broken("collectionClaimed", claimed), { Meadow = true })
		expectMended("collectionClaimed", broken("collectionClaimed", { true }), {})
	end)
end)

describe("ProfileRules.migrate with a broken size", function()
	it("takes a beast with an unknown size as a normal one", function()
		-- Reason: the cases mix the types a broken save could hold.
		for _, size in { "Huge", "large", 2, true, {} } :: { any } do
			local saved = profileNow()
			saved.beasts[2].size = size

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile).toEqual(profileNow())
			expect(mended).toEqual({ "beasts[2].size" })
		end
	end)

	it("keeps the sizes the game has", function()
		local saved = profileNow()
		saved.beasts[1].size = "Small"

		local beasts = ProfileRules.migrate(saved).beasts

		expect(beasts[1].size).toBe("Small")
		expect(beasts[2].size).toBeNil()
		expect(beasts[3].size).toBe("Large")
	end)
end)

describe("ProfileRules.migrate when it mends", function()
	it("names what it mended", function()
		local saved = profileNow()
		saved.settings = { sound = 1, music = true, effects = "Ultra", pajamas = true }
		saved.collection.meadow_common = true
		saved.collection.swamp_rare.Golden = 1
		saved.collectionClaimed = 5
		saved.beasts[3].size = "Huge"

		local _, mended = ProfileRules.migrate(saved)

		table.sort(mended)
		expect(mended).toEqual({
			"beasts[3].size",
			"collection.meadow_common",
			"collection.swamp_rare.Golden",
			"collectionClaimed",
			"settings.effects",
			"settings.sound",
		})
	end)

	it("mends a broken field that a version 5 profile already had", function()
		local saved = profileV5()
		saved.settings = "x"
		saved.collection = 5

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.settings).toEqual(DEFAULTS)
		expect(profile.collection).toEqual({})
		expect(#mended).toBe(2)
	end)
end)

describe("ProfileRules.migrate with a broken field that is strict", function()
	it("still refuses broken coins", function()
		-- Reason: each case breaks one strict field, whatever its type.
		local strict: { [string]: any } = {
			coins = -1,
			beasts = { { species = "meadow_dragon", size = "Huge" } },
			purchaseIds = { "a", 7 },
			secondChances = "many",
		}
		for field, value in strict do
			local saved, before = broken(field, value), broken(field, value)
			saved.settings = "x"
			before.settings = "x"

			expect(function()
				ProfileRules.migrate(saved)
			end).toThrow(field)
			-- Not even what could be mended was: the next server reads what was saved.
			expect(saved).toEqual(before)
		end
	end)
end)

describe("ProfileRules.template of version 6", function()
	it("gives each profile its own collection and settings", function()
		local first, second = ProfileRules.template(), ProfileRules.template()

		expect(first.settings).toEqual(DEFAULTS)
		expect(first.collection).never.toBe(second.collection)
		expect(first.collectionClaimed).never.toBe(second.collectionClaimed)
		expect(first.settings).never.toBe(second.settings)
	end)
end)

describe("RebirthRules.apply on a version 6 profile", function()
	it("keeps the collection and the settings through a rebirth", function()
		local saved = profileNow()
		saved.rebirths = 0
		saved.speed = Rebirth.Steps[1].Speed
		saved.coins = Rebirth.Steps[1].Coins

		local reborn = RebirthRules.apply(ProfileRules.migrate(saved), 1765501200)

		expect(reborn.rebirths).toBe(1)
		expect(reborn.collection).toEqual(profileNow().collection)
		expect(reborn.collectionClaimed).toEqual({ Meadow = true })
		expect(reborn.settings).toEqual(profileNow().settings)
		expect(reborn.beasts).toEqual(profileNow().beasts)
	end)
end)
