--!strict
-- Tests for version 10 of the profile (spec 009, K): what the player bought in the last visit of the night
-- peddler. An older profile bought nothing, and a broken value is mended and never keeps a player out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV9 = require(ReplicatedStorage.Tests.fixtures.ProfileV9)
local profileV10 = require(ReplicatedStorage.Tests.fixtures.ProfileV10)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- What the profile of version 10 becomes today.
local function profileNow(): any
	local profile = profileV10()
	profile.version, profile.dreamsDone = 13, 0
	profile.tutorialStep = 7
	profile.settings.pajamas = true
	return profile
end

-- What a version 10 profile whose `peddler` came as `value` loads with there, and what was mended.
local function mendedTo(value: unknown): (unknown, { string })
	local saved = profileV10()
	saved.peddler = value
	local profile, mended = ProfileRules.migrate(saved)
	expect(profile.coins).toBe(profileV10().coins)
	return profile.peddler, mended
end

describe("ProfileRules.migrate from version 9 to 10", function()
	it("brings everything of a version 9 profile, which bought nothing", function()
		local expected = profileV9()
		expected.version, expected.dreamsDone = 13, 0
		expected.tutorialStep = 7
		expected.settings.pajamas = true
		expected.peddler = { visit = 0, shelves = {} }

		local profile, mended = ProfileRules.migrate(profileV9())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("changes nothing when it runs twice", function()
		local once = profileV10()
		once.version = 9

		expect((ProfileRules.migrate(once))).toEqual(profileNow())
	end)
end)

describe("ProfileRules.migrate from version 10", function()
	it("brings everything of a version 10 profile, with nothing to mend", function()
		local profile, mended = ProfileRules.migrate(profileV10())

		expect(profile).toEqual(profileNow())
		expect(mended).toEqual({})
	end)
end)

describe("ProfileRules.migrate and what was bought from the peddler", function()
	it("keeps what is well", function()
		local value, mended = mendedTo({ visit = 7, shelves = { 2 } })
		expect(value).toEqual({ visit = 7, shelves = { 2 } })
		expect(mended).toEqual({})
	end)

	it("forgets what is broken and lets the player in", function()
		-- Reason: the cases mix the types a broken save could hold.
		local BROKEN: { any } = {
			7,
			{ visit = "today", shelves = {} },
			{ visit = 7.5, shelves = {} },
			{ visit = 7 },
			{ visit = 7, shelves = { 0 } },
			{ visit = 7, shelves = { "first" } },
			{ visit = 7, shelves = { 1, 2, 3, 1 } },
		}
		for _, broken in BROKEN do
			local value, mended = mendedTo(broken)
			expect(value).toEqual({ visit = 0, shelves = {} })
			expect(mended).toEqual({ "peddler" })
		end
	end)
end)

describe("RebirthRules.apply with something bought from the peddler", function()
	it("keeps it: a rebirth does not fill his shelves", function()
		local profile = ProfileRules.migrate(profileV10())
		profile.speed, profile.coins = 1e6, 1e9

		expect(RebirthRules.apply(profile, 1765000600).peddler).toEqual(profileV10().peddler)
	end)
end)
