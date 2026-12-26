--!strict
-- Tests for version 13 of the profile (spec 013): the tutorial has one more step, the fourth. Who was past that place
-- is one number later: nobody does a step twice and nobody loses one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local profileV12 = require(ReplicatedStorage.Tests.fixtures.ProfileV12)
local profileV13 = require(ReplicatedStorage.Tests.fixtures.ProfileV13)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- What version 12 asked of a player with so many steps done, from 0: the goal with empty arms.
local ASKED = { "capture", "capture", "collect", "train", "rare", "upgrade", "nothing" }

describe("ProfileRules.migrate from version 12 to 13", function()
	it("brings everything of a version 12 profile, with its tutorial done", function()
		local profile, mended = ProfileRules.migrate(profileV12())

		expect(profile).toEqual(profileV13())
		expect(mended).toEqual({})
	end)

	it(
		"asks who stopped at each step for the same, but the new one before the treadmill",
		function()
			for index, asked in ASKED do
				local saved, expected = profileV12(), profileV12()
				saved.tutorialStep = index - 1

				local profile = ProfileRules.migrate(saved)

				local now = if asked == "train" then "uncommon" else asked
				local goal = TutorialRules.goalOf(profile.tutorialStep, false) or "nothing"
				expect({ index, goal }).toEqual({ index, now })
				expected.version, expected.tutorialStep = 13, profile.tutorialStep
				expect(profile).toEqual(expected)
			end
		end
	)

	it("changes nothing when it runs twice on who finished", function()
		local once = profileV13()
		once.version = 12

		expect((ProfileRules.migrate(once))).toEqual(profileV13())
	end)

	it("keeps out a broken step, as it was saved", function()
		-- Reason: the cases mix the types a broken save could hold.
		local BROKEN: { any } = { "four", 4.5, 8, -1 }
		for _, broken in BROKEN do
			local saved = profileV12()
			saved.tutorialStep = broken
			expect(function()
				ProfileRules.migrate(saved)
			end).toThrow("tutorialStep")
			expect({ saved.version, saved.tutorialStep }).toEqual({ 12, broken })
		end
	end)
end)

describe("ProfileRules.migrate from version 13", function()
	it("returns a profile of this version as it was saved, whatever its step", function()
		for done = 0, TutorialRules.STEPS do
			local saved, expected = profileV13(), profileV13()
			saved.tutorialStep, expected.tutorialStep = done, done

			local profile, mended = ProfileRules.migrate(saved)

			expect(profile).toEqual(expected)
			expect(mended).toEqual({})
		end
	end)
end)
