--!strict
-- Tests for BeastRegistry: how the game finds a species of Config/Beasts by id or by biome.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beasts = require(ReplicatedStorage.Shared.Config.Beasts)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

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
			-- The Legendary of Meadow comes from Config.Legendary (R001-T067); the next test counts it.
			if species.rarity == "Legendary" then
				continue
			end
			table.insert(ids, species.id)
			table.insert(rarities, species.rarity)
		end

		expect(ids).toEqual({ "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" })
		expect(rarities).toEqual({ "Common", "Uncommon", "Rare", "Epic" })
	end)

	it("knows the Legendary species after the species of Config.Beasts", function()
		local expected = 0
		for _, list in { Beasts, Legendary.Species } do
			for _, species in list do
				if species.biome == "Meadow" then
					expected += 1
				end
			end
		end

		expect(#BeastRegistry.inBiome("Meadow")).toBe(expected)
		for _, species in Legendary.Species do
			expect(BeastRegistry.get(species.id)).toBe(species)
		end
	end)
end)

describe("BeastRegistry in Swamp", function()
	it("lists the four species of Swamp from Common to Epic", function()
		local ids, rarities = {}, {}
		for _, species in BeastRegistry.inBiome("Swamp") do
			-- The Legendary of Swamp comes from Config.Legendary (R001-T067).
			if species.rarity == "Legendary" then
				continue
			end
			table.insert(ids, species.id)
			table.insert(rarities, species.rarity)
		end

		expect(ids).toEqual({ "swamp_common", "swamp_uncommon", "swamp_rare", "swamp_epic" })
		expect(rarities).toEqual({ "Common", "Uncommon", "Rare", "Epic" })
	end)
end)

describe("BeastRegistry with the Legendary", function()
	it("lists one Legendary in each biome after its four species", function()
		for _, biome in WorldLayout.biomes() do
			local rarities = {}
			for _, species in BeastRegistry.inBiome(biome) do
				table.insert(rarities, species.rarity)
			end

			expect(rarities).toEqual({ "Common", "Uncommon", "Rare", "Epic", "Legendary" })
		end
	end)
end)

describe("BeastRegistry in Canyon", function()
	it("lists the four species of Canyon from Common to Epic", function()
		local ids, rarities = {}, {}
		for _, species in BeastRegistry.inBiome("Canyon") do
			-- The Legendary of Canyon comes from Config.Legendary (R001-T067).
			if species.rarity == "Legendary" then
				continue
			end
			table.insert(ids, species.id)
			table.insert(rarities, species.rarity)
		end

		expect(ids).toEqual({ "canyon_common", "canyon_uncommon", "canyon_rare", "canyon_epic" })
		expect(rarities).toEqual({ "Common", "Uncommon", "Rare", "Epic" })
	end)
end)

describe("BeastRegistry in Frost and Volcano", function()
	it("names their four species and their Legendary, from Common on", function()
		local names: { [string]: { string } } = {}
		for _, biome in { "Frost", "Volcano" } do
			names[biome] = {}
			for index, species in BeastRegistry.inBiome(biome) do
				table.insert(names[biome], species.name)
				expect(species.rarity).toBe(Beast.Rarities[index])
				expect(species.id).toBe(string.lower(`{biome}_{species.rarity}`))
			end
		end

		expect(names).toEqual({
			Frost = {
				"Frosty Flopper",
				"Glacier Grump",
				"Snowdrift Snorer",
				"Blizzard Dozer",
				"Aurora Slumberer",
			},
			Volcano = {
				"Ember Napper",
				"Cinder Slumber",
				"Magma Mumbler",
				"Obsidian Dreamer",
				"Eruption King",
			},
		})
	end)
end)
