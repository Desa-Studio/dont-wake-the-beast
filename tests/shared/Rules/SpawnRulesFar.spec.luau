--!strict
-- Tests for SpawnRules in Frost and Volcano (plan-s7.md of spec 003): the obstacles each one has, and
-- that no walk through a biome is free of potholes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 20
-- Where the walks go, across the strip: up to where a character standing against a wall can be.
local WALK_XS = { -98, -75, -40, 0, 40, 75, 98 }
-- How near the shares of the rows have to be to what the plan says.
local CLOSE = 1e-9

-- How many potholes, rocks, pools of mud and wild beasts of `seed` there are in `biome`, and whether
-- every pothole lies between the shares `from` and `to` of its strip.
local function hazardsOf(seed: number, biome: string, from: number, to: number): { [string]: any }
	local strip, inPlace, rows = WorldLayout.biome(biome), true, {}
	for _, hole in SpawnRules.potholes(seed, biome) do
		local along = (-hole.center.z - strip.start) / strip.length
		inPlace = inPlace and along >= from - CLOSE and along <= to + CLOSE
		rows[hole.center.z] = true
	end
	local rowCount = 0
	for _ in rows do
		rowCount += 1
	end
	return {
		rows = rowCount,
		inPlace = inPlace,
		rocks = #SpawnRules.rocks(seed, biome),
		mud = #SpawnRules.mud(seed, biome),
		wild = #SpawnRules.patrols(seed, biome),
	}
end

describe("SpawnRules in Frost and Volcano", function()
	it("lays in Frost potholes past the whale, rocks and wild beasts, and no mud", function()
		for seed = 1, SEEDS do
			expect(hazardsOf(seed, "Frost", 0.78, 0.88)).toEqual({
				rows = 4,
				inPlace = true,
				rocks = 5,
				mud = 0,
				wild = 2,
			})
		end
	end)

	it("lays in Volcano every kind of obstacle", function()
		for seed = 1, SEEDS do
			expect(hazardsOf(seed, "Volcano", 0.45, 0.55)).toEqual({
				rows = 4,
				inPlace = true,
				rocks = 10,
				mud = 4,
				wild = 3,
			})
		end
	end)

	it("draws the numbers of each biome apart", function()
		local first: { [number]: string } = {}
		for _, biome in WorldLayout.biomes() do
			for _, kind in { "spawns", "mud", "rocks", "patrols", "sizes" } do
				local roll = SpawnRules.rngFor(1, biome, kind):NextNumber()
				expect({ biome, kind, first[roll] }).toEqual({ biome, kind, nil })
				first[roll] = `{biome} {kind}`
			end
		end
	end)
end)

describe("SpawnRules.potholes on the way", function()
	it("puts at least two potholes in every straight walk through every biome", function()
		for _, biome in WorldLayout.biomes() do
			local strip = WorldLayout.biome(biome)
			for seed = 1, SEEDS do
				local holes = SpawnRules.potholes(seed, biome)
				for _, x in WALK_XS do
					local from = { x = x, z = -(strip.start + strip.length) }
					local crossed = #ZoneRules.entered(from, { x = x, z = -strip.start }, holes)
					expect({ biome, seed, x, crossed >= 2 }).toEqual({ biome, seed, x, true })
				end
			end
		end
	end)
end)
