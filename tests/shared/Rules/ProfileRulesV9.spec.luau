--!strict
-- Tests for version 9 of the profile (spec 009): what the player did of the goals past the list. An older
-- profile did none, and what comes broken starts again and never keeps a player out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV8 = require(ReplicatedStorage.Tests.fixtures.ProfileV8)
local profileV9 = require(ReplicatedStorage.Tests.fixtures.ProfileV9)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- What the profile of version 9 becomes today.
local function profileNow(): any
	local profile = profileV9()
	profile.version, profile.settings.pajamas = 13, true
	profile.tutorialStep = 7
	profile.peddler, profile.dreamsDone = { visit = 0, shelves = {} }, 0
	return profile
end

-- The tally of a version 9 profile that came with `value`, and what was mended of it.
local function mendedTo(value: unknown): (unknown, { string })
	local saved = profileV9()
	saved.goalTally = value
	local profile, mended = ProfileRules.migrate(saved)
	expect(profile.coins).toBe(profileV9().coins)
	return profile.goalTally, mended
end

describe("ProfileRules.migrate from version 8 to 9", function()
	it("brings everything of a version 8 profile, with none of those goals done", function()
		local expected = profileV8()
		expected.version, expected.settings.pajamas = 13, true
		expected.tutorialStep = 7
		expected.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0

		local profile, mended = ProfileRules.migrate(profileV8())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("changes nothing when it runs twice", function()
		local once = profileV9()
		once.version = 8

		expect((ProfileRules.migrate(once))).toEqual(profileNow())
	end)
end)

describe("ProfileRules.migrate from version 9", function()
	it("brings everything of a version 9 profile, with nothing to mend", function()
		local profile, mended = ProfileRules.migrate(profileV9())

		expect(profile).toEqual(profileNow())
		expect(mended).toEqual({})
	end)

	it("starts again only what is broken of the goals", function()
		local tally, mended = mendedTo({
			big = { rebirth3 = true, frost = "yes" },
			giant = 1,
			errands = -1,
			count = 2,
		})

		expect(tally).toEqual({ big = { rebirth3 = true }, giant = false, errands = 0, count = 2 })
		expect(mended).toEqual({
			"goalTally.big.frost",
			"goalTally.giant",
			"goalTally.errands",
		})
		-- Reason: the cases mix the types a broken save could hold.
		for _, value in { 7, "all", true } :: { any } do
			local new, why = mendedTo(value)
			expect(new).toEqual({ big = {}, giant = false, errands = 0, count = 0 })
			expect(why).toEqual({ "goalTally" })
		end
	end)

	it("takes out what has no name: a table that mixes a list with names never saves", function()
		-- Reason: a broken save, with keys of two types.
		local saved: { [any]: any } =
			{ big = { frost = true }, giant = true, errands = 3, count = 1 }
		saved[1] = "old"
		local tally, mended = mendedTo(saved)

		expect(tally).toEqual({ big = { frost = true }, giant = true, errands = 3, count = 1 })
		expect(mended).toEqual({ "goalTally.1" })
	end)

	it("keeps those goals through a rebirth", function()
		local profile = ProfileRules.migrate(profileV9())
		profile.speed, profile.coins = 1e9, 1e9

		expect(RebirthRules.apply(profile, 1765000600).goalTally).toEqual(profileV9().goalTally)
	end)
end)
