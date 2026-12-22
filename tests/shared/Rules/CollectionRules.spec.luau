--!strict
-- Tests for CollectionRules: which form of a species a beast counts as, and what a pen has already
-- shown (decision D95).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("CollectionRules.formOf", function()
	it("is the mutation of the beast, or Normal without one", function()
		expect(CollectionRules.formOf({ species = "meadow_common" })).toBe("Normal")
		expect(CollectionRules.formOf({ species = "meadow_common", mutation = "Shadow" })).toBe(
			"Shadow"
		)
	end)

	it("does not count the size", function()
		expect(CollectionRules.formOf({ species = "meadow_common", size = "Large" })).toBe("Normal")
	end)
end)

describe("CollectionRules.fromBeasts", function()
	it("notes each species and form of a pen once", function()
		expect(CollectionRules.fromBeasts({
			{ species = "meadow_common" },
			{ species = "meadow_common", size = "Large" },
			{ species = "meadow_common", mutation = "Golden" },
			{ species = "swamp_rare", size = "Small" },
		})).toEqual({
			meadow_common = { Normal = true, Golden = true },
			swamp_rare = { Normal = true },
		})
	end)

	it("notes nothing for an empty pen", function()
		expect(CollectionRules.fromBeasts({})).toEqual({})
	end)
end)
