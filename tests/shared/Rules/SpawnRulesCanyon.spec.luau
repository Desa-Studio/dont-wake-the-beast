--!strict
-- Tests for SpawnRules in Canyon (decision D80): its rocks, the patrols of its wild beasts and
-- the sleeping beasts, none on top of another.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

local SEEDS = 20
-- What a player with a cart needs to walk through, with room to spare.
local GAP = 14

local function strip(): WorldLayout.Biome
	return WorldLayout.biome("Canyon")
end

-- How far along the strip of Canyon `point` is, as a share of its length.
local function alongOf(point: Point): number
	return (-point.z - strip().start) / strip().length
end

-- Whether some x of the strip has GAP studs free of the rocks that `z` crosses.
local function isOpenAt(rocks: { Zone }, z: number): boolean
	local edge = strip().width / 2
	local crossed: { Zone } = {}
	for _, rock in rocks do
		if math.abs(rock.center.z - z) <= rock.size.z / 2 then
			table.insert(crossed, rock)
		end
	end
	table.sort(crossed, function(a: Zone, b: Zone): boolean
		return a.center.x < b.center.x
	end)
	local free = -edge
	for _, rock in crossed do
		if rock.center.x - rock.size.x / 2 - free >= GAP then
			return true
		end
		free = math.max(free, rock.center.x + rock.size.x / 2)
	end
	return edge - free >= GAP
end

-- Whether the rectangles of `a` and `b` overlap.
local function overlap(a: Zone, b: Zone): boolean
	return math.abs(a.center.x - b.center.x) < (a.size.x + b.size.x) / 2
		and math.abs(a.center.z - b.center.z) < (a.size.z + b.size.z) / 2
end

-- How far its head reaches past the end of the patrol of a wild beast, in studs.
local HEAD_REACH = 4.9

-- A seed that draws a rock where the head of a wild beast turns, if its ground is 8 studs deep.
local TIGHT_SEED = 255

-- The ground the wild beast of the patrol around `center` runs over, 4 studs wide.
local function lane(center: Point): Zone
	local wild = assert(Biomes.Canyon.Wild, "Canyon has wild beasts")
	return { center = center, size = { x = wild.Length + 2 * HEAD_REACH, z = 4 } }
end

describe("SpawnRules.rocks", function()
	it("lays 10 rocks in Canyon, none closing the strip", function()
		local config = assert(Biomes.Canyon.Rocks, "Canyon has rocks")
		for seed = 1, SEEDS do
			local rocks = SpawnRules.rocks(seed, "Canyon")
			expect(#rocks).toBe(10)
			for _, rock in rocks do
				local along = alongOf(rock.center)
				expect(along >= config.From and along <= config.To).toBe(true)
				for _, size in { rock.size.x, rock.size.z } do
					expect(size >= config.MinSize and size <= config.MaxSize).toBe(true)
				end
				expect(math.abs(rock.center.x) + rock.size.x / 2 <= strip().width / 2).toBe(true)
				expect(isOpenAt(rocks, rock.center.z)).toBe(true)
			end
		end
	end)

	it("gives the same rocks for the same seed and none to the other biomes", function()
		expect(SpawnRules.rocks(3, "Canyon")).toEqual(SpawnRules.rocks(3, "Canyon"))
		expect(SpawnRules.rocks(3, "Canyon")).never.toEqual(SpawnRules.rocks(4, "Canyon"))
		expect(SpawnRules.rocks(3, "Meadow")).toEqual({})
		expect(SpawnRules.rocks(3, "Swamp")).toEqual({})
	end)
end)

describe("SpawnRules.patrols", function()
	it(
		"centers 2 patrols in Canyon, each wholly inside the strip and in its own stretch",
		function()
			local wild = assert(Biomes.Canyon.Wild, "Canyon has wild beasts")
			for seed = 1, SEEDS do
				local patrols = SpawnRules.patrols(seed, "Canyon")
				expect(#patrols).toBe(2)
				for index, center in patrols do
					local share = (wild.To - wild.From) / wild.Count
					local along = alongOf(center)
					expect(along >= wild.From + (index - 1) * share - 1e-9).toBe(true)
					expect(along <= wild.From + index * share + 1e-9).toBe(true)
					expect(math.abs(center.x) + wild.Length / 2 <= strip().width / 2 - 24 + 1e-9).toBe(
						true
					)
				end
			end
			expect(SpawnRules.patrols(1, "Swamp")).toEqual({})
		end
	)

	it("keeps the rocks out of the way of the wild beasts", function()
		for index = 0, SEEDS do
			local seed = if index == 0 then TIGHT_SEED else index
			local rocks = SpawnRules.rocks(seed, "Canyon")
			for _, center in SpawnRules.patrols(seed, "Canyon") do
				for _, rock in rocks do
					expect(overlap(rock, lane(center))).toBe(false)
				end
			end
		end
	end)
end)

-- Whether a beast of 4 by 4 studs asleep at `point` is on a rock or a patrol of `seed`.
local function isBuried(seed: number, point: Point): boolean
	local body: Zone = { center = point, size = { x = 4, z = 4 } }
	for _, rock in SpawnRules.rocks(seed, "Canyon") do
		if overlap(body, rock) then
			return true
		end
	end
	for _, center in SpawnRules.patrols(seed, "Canyon") do
		if overlap(body, lane(center)) then
			return true
		end
	end
	return false
end

describe("SpawnRules sleeping beasts of Canyon", function()
	it("puts 5, 3, 2 and 1 beasts of Canyon, none on a rock or in a patrol", function()
		for seed = 1, SEEDS do
			local counts: { [string]: number } = {}
			for _, spawn in SpawnRules.points(seed, "Canyon") do
				local species = BeastRegistry.get(spawn.species)
				counts[species.rarity] = (counts[species.rarity] or 0) + 1
				expect(species.biome).toBe("Canyon")
				expect(isBuried(seed, spawn.point)).toBe(false)
			end
			expect(counts).toEqual({ Common = 5, Uncommon = 3, Rare = 2, Epic = 1 })
		end
	end)
end)

describe("SpawnRules clear draws in Canyon", function()
	it("draws any other point clear of them too, the same for the same seed", function()
		-- What a Legendary needs: a band of its own instead of one of Config/Biomes.
		local band = { from = 0.85, to = 0.97 }
		for seed = 1, SEEDS do
			local blocked = SpawnRules.blocked(seed, "Canyon")
			local rng, again = Random.new(seed), Random.new(seed)
			for _ = 1, 20 do
				local point = SpawnRules.drawClear(rng, "Canyon", band, blocked)
				expect(isBuried(seed, point)).toBe(false)
				expect(alongOf(point) >= 0.85 - 1e-9 and alongOf(point) <= 0.97 + 1e-9).toBe(true)
				expect(SpawnRules.drawClear(again, "Canyon", band, blocked)).toEqual(point)
			end
		end
	end)

	it("respawns a beast clear of the rocks and the patrols", function()
		for seed = 1, SEEDS do
			local rng = Random.new(seed)
			local blocked = SpawnRules.blocked(seed, "Canyon")
			for _, spawn in SpawnRules.points(seed, "Canyon") do
				local point = SpawnRules.respawnPoint(rng, spawn.species, "Canyon", {
					previous = spawn.point,
					blocked = blocked,
				})
				expect(isBuried(seed, point)).toBe(false)
			end
		end
	end)

	it("blocks in Meadow only what the map has there for every seed", function()
		-- It has no rocks and no wild beasts (decision D41 of spec 003).
		local blocked = SpawnRules.blocked(1, "Meadow")
		expect(#blocked > 0).toBe(true)
		expect(SpawnRules.blocked(2, "Meadow")).toEqual(blocked)
	end)
end)
