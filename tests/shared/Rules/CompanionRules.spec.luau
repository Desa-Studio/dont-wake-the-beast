--!strict
-- Tests for CompanionRules: which beast of a pen follows its player, how it is written and how big it is
-- drawn (spec 007, M1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CompanionRules = require(ReplicatedStorage.Shared.Rules.CompanionRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type PenEntry = Economy.PenEntry

local COMMON: PenEntry = { species = "meadow_common" }
local SHADOW: PenEntry = { species = "meadow_common", mutation = "Shadow" }
local EPIC: PenEntry = { species = "meadow_epic" }
local GOLDEN_EPIC: PenEntry = { species = "meadow_epic", mutation = "Golden" }
local CRYSTAL_EPIC: PenEntry = { species = "meadow_epic", mutation = "Crystal" }
-- As rare as EPIC, from a biome that pays more.
local SWAMP_EPIC: PenEntry = { species = "swamp_epic" }

describe("The best of a pen", function()
	it("is the rarest, whatever the others wear", function()
		expect(CompanionRules.best({ SHADOW, EPIC, COMMON })).toBe(EPIC)
	end)

	it("is the one with the rarest mutation among the rarest", function()
		expect(CompanionRules.best({ SWAMP_EPIC, GOLDEN_EPIC, CRYSTAL_EPIC })).toBe(CRYSTAL_EPIC)
	end)

	it("is the one that makes more coins among equals", function()
		expect(CompanionRules.best({ EPIC, SWAMP_EPIC })).toBe(SWAMP_EPIC)
	end)

	it("is the first one of two alike", function()
		local first, second = table.clone(EPIC), table.clone(EPIC)
		expect(CompanionRules.best({ first, second })).toBe(first)
	end)

	it("is nobody in an empty pen", function()
		expect(CompanionRules.best({})).toBeNil()
	end)
end)

describe("The key of a companion", function()
	it("is its species, with its mutation when it has one", function()
		expect(CompanionRules.keyOf(EPIC)).toBe("meadow_epic")
		expect(CompanionRules.keyOf(SHADOW)).toBe("meadow_common:Shadow")
	end)

	it("reads back as the species and the mutation it was written with", function()
		expect({ CompanionRules.read("meadow_epic") }).toEqual({ "meadow_epic" })
		expect({ CompanionRules.read("meadow_common:Shadow") }).toEqual({
			"meadow_common",
			"Shadow",
		})
	end)

	it("reads nothing from what the game does not have", function()
		for _, key in { "", "nobody", "meadow_epic:Rusty", "meadow_epic:", ":Shadow", "a:b:c" } do
			expect({ key, (CompanionRules.read(key)) }).toEqual({ key })
		end
		for _, value in { 7 :: unknown, true, {} } do
			expect((CompanionRules.read(value))).toBeNil()
		end
	end)
end)

describe("Who follows", function()
	it("is the best when nobody was chosen", function()
		expect(CompanionRules.follower({ COMMON, EPIC }, "")).toBe(EPIC)
	end)

	it("is the chosen one while it is in the pen", function()
		expect(CompanionRules.follower({ EPIC, SHADOW }, "meadow_common:Shadow")).toBe(SHADOW)
	end)

	it("is the best again once the chosen one left", function()
		expect(CompanionRules.follower({ EPIC, COMMON }, "meadow_common:Shadow")).toBe(EPIC)
	end)
end)

describe("The scale of a companion", function()
	it("is a third of its size", function()
		expect(CompanionRules.scaleFor(6)).toBeCloseTo(1 / 3)
	end)

	it("is what leaves a giant three studs tall", function()
		expect(CompanionRules.scaleFor(15)).toBeCloseTo(0.2)
	end)

	it("is what keeps a tiny one in sight, and never over its size", function()
		expect(CompanionRules.scaleFor(2.6)).toBeCloseTo(0.5)
		expect(CompanionRules.scaleFor(1)).toBe(1)
	end)
end)
