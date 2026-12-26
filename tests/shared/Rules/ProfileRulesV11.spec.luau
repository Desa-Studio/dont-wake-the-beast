--!strict
-- Tests for version 11 of the profile (spec 010, P): when the beast in the Dream Bed wakes up and how many dreams
-- ended. An older profile has nobody in it. A broken value is mended and never keeps a player out, nor takes a
-- beast from them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local profileV10 = require(ReplicatedStorage.Tests.fixtures.ProfileV10)
local profileV11 = require(ReplicatedStorage.Tests.fixtures.ProfileV11)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- What the profile of version 11 becomes today.
local function profileNow(): any
	local profile = profileV11()
	profile.version, profile.settings.pajamas = 13, true
	profile.tutorialStep = 7
	return profile
end

describe("ProfileRules.migrate from version 10 to 11", function()
	it("brings everything of a version 10 profile, with nobody in the bed", function()
		local expected = profileV10()
		expected.version, expected.dreamsDone = 13, 0
		expected.tutorialStep = 7
		expected.settings.pajamas = true

		local profile, mended = ProfileRules.migrate(profileV10())

		expect(profile).toEqual(expected)
		expect(mended).toEqual({})
	end)

	it("changes nothing when it runs twice", function()
		local once = profileV11()
		once.version = 10

		expect((ProfileRules.migrate(once))).toEqual(profileNow())
	end)
end)

describe("ProfileRules.migrate from version 11", function()
	it(
		"brings everything of a version 11 profile, with nothing to mend: its beast sleeps on",
		function()
			local profile, mended = ProfileRules.migrate(profileV11())

			expect(profile).toEqual(profileNow())
			expect(profile.beasts[2].wakesAt).never.toBeNil()
			expect(mended).toEqual({})
		end
	)
end)

describe("ProfileRules.migrate and a broken Dream Bed", function()
	it("wakes up, as it was, a beast whose hour is broken", function()
		-- Reason: the cases mix the types a broken save could hold.
		local BROKEN: { any } = { "tomorrow", -5, 0 / 0, math.huge, {}, true }
		for _, broken in BROKEN do
			local saved = profileV11()
			saved.beasts[2].wakesAt = broken

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile.beasts).toEqual(profileV10().beasts)
			expect(mended).toEqual({ "beasts[2].wakesAt" })
		end
	end)

	it("starts the count of dreams again when it is broken", function()
		local BROKEN: { any } = { "many", -1, 2.5, 0 / 0, {} }
		for _, broken in BROKEN do
			local saved = profileV11()
			saved.dreamsDone = broken

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile.dreamsDone).toBe(0)
			expect(mended).toEqual({ "dreamsDone" })
		end
	end)
end)

describe("RebirthRules.apply with a beast in the Dream Bed", function()
	it("keeps it asleep, and the dreams done", function()
		local profile = ProfileRules.migrate(profileV11())
		profile.speed, profile.coins = 1e6, 1e9

		local reborn = RebirthRules.apply(profile, 1765000600)

		expect(reborn.beasts).toEqual(profileV11().beasts)
		expect(reborn.dreamsDone).toBe(4)
	end)
end)
