--!strict
-- Tests for version 8 of the profile (spec 007): the species and mutations whose reward waits. An older
-- profile owes nothing, and a broken entry is taken out and never keeps a player out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV7 = require(ReplicatedStorage.Tests.fixtures.ProfileV7)
local profileV8 = require(ReplicatedStorage.Tests.fixtures.ProfileV8)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("ProfileRules.migrate from version 7 to 8", function()
	it("brings everything of a version 7 profile and owes nothing for it", function()
		local expected = profileV7()
		expected.version = 8
		expected.collectionDue = {}

		local profile, mended = ProfileRules.migrate(profileV7())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("changes nothing when it runs twice", function()
		local once = profileV8()
		once.version = 7

		expect((ProfileRules.migrate(once))).toEqual(profileV8())
	end)
end)

describe("ProfileRules.migrate from version 8", function()
	it("returns a version 8 profile as it was saved, with nothing to mend", function()
		local profile, mended = ProfileRules.migrate(profileV8())

		expect(profile).toEqual(profileV8())
		expect(mended).toEqual({})
	end)

	it("takes out what is broken of the rewards and keeps the rest", function()
		local saved = profileV8()
		saved.collectionDue = {
			meadow_epic = { Shadow = true, Golden = 1 },
			swamp_rare = {},
			swamp_epic = "all",
		}

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.collectionDue).toEqual({ meadow_epic = { Shadow = true } })
		table.sort(mended)
		expect(mended).toEqual({
			"collectionDue.meadow_epic.Golden",
			"collectionDue.swamp_epic",
			"collectionDue.swamp_rare",
		})
		expect(profile.collection).toEqual(profileV8().collection)
	end)

	it("lets in a player whose rewards are not a table", function()
		local saved = profileV8()
		saved.collectionDue = "many"

		local profile, mended = ProfileRules.migrate(saved)

		expect(profile.collectionDue).toEqual({})
		expect(mended).toEqual({ "collectionDue" })
	end)
end)

describe("RebirthRules.apply with rewards to collect", function()
	it("keeps them", function()
		local profile = ProfileRules.migrate(profileV8())
		profile.speed, profile.coins = 1e6, 1e9

		expect(RebirthRules.apply(profile, 1765000600).collectionDue).toEqual(
			profileV8().collectionDue
		)
	end)
end)
