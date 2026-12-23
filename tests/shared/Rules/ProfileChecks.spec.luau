--!strict
-- Tests for ProfileChecks: each check adds its problems to the list it is given. What each field
-- accepts is tested through ProfileRules.validate, in ProfileRulesValidate and ProfileRulesShop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileChecks = require(ReplicatedStorage.Shared.Rules.ProfileChecks)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("ProfileChecks", function()
	it("finds nothing in the profile of a new player", function()
		local profile = ProfileRules.template()
		local problems: { string } = {}

		ProfileChecks.checkUpgrades(profile.upgrades, problems)
		ProfileChecks.checkNumbers(profile, problems)
		ProfileChecks.checkBeasts(profile.beasts, problems)
		ProfileChecks.checkBiomes(profile.biomes, problems)
		ProfileChecks.checkShop(profile, problems)

		expect(problems).toEqual({})
	end)

	it("names every broken field of the shop after the problems already found", function()
		local profile = ProfileRules.template()
		profile.speedStep = 9
		profile.secondChances = -1
		profile.tutorialStep = ProfileChecks.TUTORIAL_STEPS + 1
		profile.purchaseIds = { "a", "" }
		local problems = { "an earlier problem" }

		ProfileChecks.checkShop(profile, problems)

		expect(#problems).toBe(5)
		expect(problems[1]).toBe("an earlier problem")
		for index, field in { "speedStep", "secondChances", "tutorialStep", "purchaseIds[2]" } do
			expect(problems[index + 1]).toContain(field)
		end
	end)
end)
