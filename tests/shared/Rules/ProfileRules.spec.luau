--!strict
-- Tests for ProfileRules: what a new profile holds and how a saved one reaches the current version.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local profileV1 = require(ReplicatedStorage.Tests.fixtures.ProfileV1)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("ProfileRules.template", function()
	it("template is version 1 with no beasts", function()
		expect(ProfileRules.CURRENT_VERSION).toBe(1)
		expect(ProfileRules.template()).toEqual({ version = 1, createdAt = 0, beasts = {} })
	end)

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
	it("returns a version 1 profile as it was saved, in the same table", function()
		local saved = profileV1()

		local profile = ProfileRules.migrate(saved)

		expect(profile).toBe(saved)
		expect(profile).toEqual(profileV1())
	end)

	it("migrate fills missing fields and keeps existing beasts", function()
		local saved = profileV1()
		saved.createdAt = nil

		local profile = ProfileRules.migrate(saved)

		expect(profile.createdAt).toBe(0)
		expect(profile.version).toBe(1)
		expect(profile.beasts).toEqual(profileV1().beasts)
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
	it("throws when the version is missing or is not a whole number", function()
		for _, version in { nil :: any, "1", 1.5, 0 / 0 } do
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

describe("ProfileRules.markCreated", function()
	it("sets createdAt on a profile that does not have it yet", function()
		local profile = ProfileRules.template()

		ProfileRules.markCreated(profile, 1765497600)

		expect(profile.createdAt).toBe(1765497600)
	end)

	it("keeps the createdAt a profile already has", function()
		local profile = ProfileRules.migrate(profileV1())

		ProfileRules.markCreated(profile, 1800000000)

		expect(profile.createdAt).toBe(1765497600)
	end)
end)
