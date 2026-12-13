--!strict
-- Tests for BeastRegistry: how the game finds a species of Config/Beasts by id or by biome.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("BeastRegistry", function()
	it("get returns the species of a known id", function()
		local species = BeastRegistry.get("meadow_rare")

		expect(species.id).toBe("meadow_rare")
		expect(species.name).toBe("Snorehorn")
		expect(BeastRegistry.has("meadow_rare")).toBe(true)
	end)

	it("get throws naming an unknown id", function()
		expect(function()
			BeastRegistry.get("nope")
		end).toThrow(`unknown species "nope"`)
		expect(BeastRegistry.has("nope")).toBe(false)
	end)

	it("lists the four species of Meadow from Common to Epic", function()
		local ids, rarities = {}, {}
		for _, species in BeastRegistry.inBiome("Meadow") do
			table.insert(ids, species.id)
			table.insert(rarities, species.rarity)
		end

		expect(ids).toEqual({ "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" })
		expect(rarities).toEqual({ "Common", "Uncommon", "Rare", "Epic" })
		expect(BeastRegistry.inBiome("Swamp")).toEqual({})
	end)
end)
