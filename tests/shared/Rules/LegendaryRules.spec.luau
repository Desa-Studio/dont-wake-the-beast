--!strict
-- Tests for LegendaryRules: when the next Legendary comes, in which biome and of which species
-- (decision D81).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local LegendaryRules = require(ReplicatedStorage.Shared.Rules.LegendaryRules)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The biomes picked from `biomes` as the roll goes from 0 to 1, without repeats, in order.
local function pickedFrom(biomes: { string }): { string }
	local picked = {}
	for step = 0, 100 do
		local biome = LegendaryRules.pick(biomes, step / 100)
		if not table.find(picked, biome) then
			table.insert(picked, biome)
		end
	end
	return picked
end

describe("LegendaryRules", function()
	it("spawns the next one between 600 and 900 s", function()
		expect(LegendaryRules.nextAt(1000, 0)).toBe(1600)
		expect(LegendaryRules.nextAt(1000, 0.5)).toBe(1750)
		expect(LegendaryRules.nextAt(1000, 1)).toBe(1900)
	end)

	it("picks only among the biomes that exist", function()
		expect(pickedFrom({ "Meadow", "Swamp" })).toEqual({ "Meadow", "Swamp" })
		-- Reason: pick takes plain names; this list holds only string literals.
		local all = Biome.Names :: { string }
		expect(pickedFrom(all)).toEqual(all)
		-- A biome without a Legendary of its own is never picked.
		expect(pickedFrom({ "Atlantis", "Swamp" })).toEqual({ "Swamp" })
	end)

	it("throws when no biome has a Legendary", function()
		expect(function()
			LegendaryRules.pick({ "Atlantis" }, 0)
		end).toThrow("no biome with a Legendary")
	end)

	it("knows the Legendary of each biome", function()
		for _, biome in Biome.Names do
			local id = assert(LegendaryRules.speciesOf(biome), `expected a Legendary in {biome}`)
			local species = BeastRegistry.get(id)
			expect(species.biome).toBe(biome)
			expect(species.rarity).toBe("Legendary")
		end
		expect(LegendaryRules.speciesOf("Atlantis")).toBeNil()
	end)
end)
