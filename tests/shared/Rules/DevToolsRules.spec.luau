--!strict
-- Tests for DevToolsRules: where the development shortcuts exist and what their board says.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beasts = require(ReplicatedStorage.Shared.Config.Beasts)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("DevToolsRules.isEnabled", function()
	it("is on in Studio, whatever the universe", function()
		expect(DevToolsRules.isEnabled(0, true)).toBe(true)
		expect(DevToolsRules.isEnabled(424242, true)).toBe(true)
	end)

	it("is on in a published server of the test universe", function()
		expect(DevToolsRules.isEnabled(DevToolsConfig.TestUniverseId, false)).toBe(true)
	end)

	it("is off in a published server of any other universe", function()
		expect(DevToolsRules.isEnabled(DevToolsConfig.TestUniverseId + 1, false)).toBe(false)
		expect(DevToolsRules.isEnabled(0, false)).toBe(false)
	end)
end)

describe("Config.DevTools", function()
	it("adds a beast of a species that the catalog has", function()
		local known = false
		for _, species in Beasts do
			known = known or species.id == DevToolsConfig.TrialSpecies
		end

		expect(known).toBe(true)
	end)
end)

describe("DevToolsRules.boardText", function()
	it("lists each player with the beasts of their profile, by name", function()
		local text = DevToolsRules.boardText({
			{ name = "Zoe", beasts = 2 },
			{ name = "Ada", beasts = 0 },
		})

		expect(text).toBe("Ada: 0 beasts\nZoe: 2 beasts")
	end)

	it("counts one beast in the singular", function()
		expect(DevToolsRules.boardText({ { name = "Ada", beasts = 1 } })).toBe("Ada: 1 beast")
	end)

	it("says so when no profile is loaded", function()
		expect(DevToolsRules.boardText({})).toBe("No profiles loaded")
	end)
end)
