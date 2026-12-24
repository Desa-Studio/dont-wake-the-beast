--!strict
-- Tests for SpawnRules: where the beasts of a biome sleep and where its potholes are, from a seed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Point = WorldLayout.Point

local MEADOW = Biomes.Meadow
local STRIP = WorldLayout.biome("Meadow")
local SEEDS = 20
-- Across the strip, up to where a character standing against a wall can be (decision D60).
local WALK_XS = { -(STRIP.width / 2 - 2), -75, -40, 0, 40, 75, STRIP.width / 2 - 2 }

-- How far `point` is from the plaza, along the strip.
local function fromPlaza(point: Point): number
	return -point.z - STRIP.start
end

local function rankOf(species: string): number
	return assert(table.find(Beast.Rarities, BeastRegistry.get(species).rarity), "unknown rarity")
end

local function bandOf(species: string): Biomes.SpawnBand
	for _, band in MEADOW.Species do
		if band.species == species then
			return band
		end
	end
	error(`no band for {species}`)
end

local function isInBand(point: Point, band: Biomes.SpawnBand): boolean
	local along = fromPlaza(point)
	local half = STRIP.width / 2 - MEADOW.EdgeMargin
	return along >= band.from * STRIP.length
		and along <= band.to * STRIP.length
		and math.abs(point.x) <= half
end

-- How many potholes of `seed` a straight walk crosses, from the middle of `band` to the plaza.
local function crossings(seed: number, band: Biomes.SpawnBand, x: number): number
	local middle = STRIP.start + (band.from + band.to) / 2 * STRIP.length
	local from, to = { x = x, z = -middle }, { x = x, z = -STRIP.start }
	return #ZoneRules.entered(from, to, SpawnRules.potholes(seed, "Meadow"))
end

describe("SpawnRules.rngFor", function()
	it("gives the sizes a generator of their own", function()
		local sizes = SpawnRules.rngFor(7, "Meadow", "sizes")

		expect(sizes:NextNumber()).toBe(Random.new(7 + 404):NextNumber())
		expect(SpawnRules.rngFor(7, "Meadow", "spawns"):NextNumber()).toBe(
			Random.new(7):NextNumber()
		)
	end)
end)

describe("SpawnRules.points", function()
	it("gives the same points for the same seed", function()
		expect(SpawnRules.points(7, "Meadow")).toEqual(SpawnRules.points(7, "Meadow"))
		expect(SpawnRules.points(7, "Meadow")).never.toEqual(SpawnRules.points(8, "Meadow"))
	end)

	it("gives 5 Common, 3 Uncommon, 2 Rare and 1 Epic in Meadow", function()
		local counts: { [string]: number } = {}
		for _, spawn in SpawnRules.points(1, "Meadow") do
			local rarity = BeastRegistry.get(spawn.species).rarity
			counts[rarity] = (counts[rarity] or 0) + 1
		end

		expect(counts).toEqual({ Common = 5, Uncommon = 3, Rare = 2, Epic = 1 })
	end)

	it("puts every rarer beast farther from the plaza than every commoner one", function()
		for seed = 1, SEEDS do
			local spawns = SpawnRules.points(seed, "Meadow")
			for _, near in spawns do
				for _, far in spawns do
					if rankOf(far.species) > rankOf(near.species) then
						expect(fromPlaza(far.point) > fromPlaza(near.point)).toBe(true)
					end
				end
			end
		end
	end)
end)

describe("SpawnRules.points limits", function()
	it("keeps every point inside the strip, 24 studs from its sides", function()
		for seed = 1, SEEDS do
			for _, spawn in SpawnRules.points(seed, "Meadow") do
				expect(math.abs(spawn.point.x) <= STRIP.width / 2 - 24).toBe(true)
				expect(isInBand(spawn.point, bandOf(spawn.species))).toBe(true)
			end
		end
	end)

	it("respawns inside the species' band and at least 20 studs from the previous point", function()
		for seed = 1, SEEDS do
			local rng = Random.new(seed)
			for _, spawn in SpawnRules.points(seed, "Meadow") do
				local point = SpawnRules.respawnPoint(rng, spawn.species, "Meadow", {
					previous = spawn.point,
					blocked = {},
				})
				local shift = Vector2.new(point.x - spawn.point.x, point.z - spawn.point.z)

				expect(isInBand(point, bandOf(spawn.species))).toBe(true)
				expect(shift.Magnitude >= 20).toBe(true)
			end
		end
	end)
end)

describe("SpawnRules.potholes", function()
	it(
		"places 8 rows of 10 by 4 stud potholes, cut by the walls, between 8 and 72 studs from the plaza",
		function()
			local rows: { [number]: number } = {}
			for _, zone in SpawnRules.potholes(1, "Meadow") do
				local along = math.round(fromPlaza(zone.center) * 1000) / 1000
				rows[along] = (rows[along] or 0) + 1
				expect(zone.size.z).toBe(4)
				expect(along >= 8 and along <= 72).toBe(true)
				expect(math.abs(zone.center.x) + zone.size.x / 2 <= STRIP.width / 2 + 1e-6).toBe(
					true
				)
				expect(
					zone.size.x == 10
						or math.abs(zone.center.x) + zone.size.x / 2 > STRIP.width / 2 - 1e-6
				).toBe(true)
			end

			local rowCount = 0
			for _, count in rows do
				rowCount += 1
				expect(count == 13 or count == 14).toBe(true)
			end
			expect(rowCount).toBe(8)
		end
	)

	it("places other potholes for another seed", function()
		expect(SpawnRules.potholes(1, "Meadow")).toEqual(SpawnRules.potholes(1, "Meadow"))
		expect(SpawnRules.potholes(1, "Meadow")).never.toEqual(SpawnRules.potholes(2, "Meadow"))
	end)

	it(
		"a straight walk from each band to the plaza crosses at least 4 potholes, for any seed",
		function()
			for seed = 1, SEEDS do
				for _, band in MEADOW.Species do
					for _, x in WALK_XS do
						expect(crossings(seed, band, x) >= 4).toBe(true)
					end
				end
			end
		end
	)
end)

describe("SpawnRules mutations", function()
	it("multiplies the chance of each one by the factor of a Golden Moon", function()
		local got = {}
		for index, roll in { 0.0059, 0.0061, 0.0359, 0.0361, 0.1859, 0.1861 } do
			got[index] = SpawnRules.mutationFor(roll, 3) or "none"
		end
		expect(got).toEqual({ "Shadow", "Crystal", "Crystal", "Golden", "Golden", "none" })
	end)

	it(
		"rolls Shadow below 0.002, Crystal below 0.012, Golden below 0.062 and nothing above",
		function()
			local rolls = { 0, 0.0019, 0.002, 0.0119, 0.012, 0.0619, 0.062, 0.5, 0.9999 }
			local got = {}
			for index, roll in rolls do
				got[index] = SpawnRules.mutationFor(roll) or "none"
			end

			expect(got).toEqual({
				"Shadow",
				"Shadow",
				"Crystal",
				"Crystal",
				"Golden",
				"Golden",
				"none",
				"none",
				"none",
			})
		end
	)

	it("lands near 5%, 1% and 0.2% in 10,000 rolls of a fixed seed", function()
		local rng = Random.new(42)
		local counts: { [string]: number } = { Golden = 0, Crystal = 0, Shadow = 0 }
		for _ = 1, 10000 do
			local mutation = SpawnRules.rollMutation(rng)
			if mutation then
				counts[mutation] += 1
			end
		end

		-- Tolerance: about four standard deviations around 500, 100 and 20 of 10,000 rolls, wide
		-- enough that a fair roll never fails and narrow enough to catch a swapped threshold.
		expect(counts.Golden >= 400 and counts.Golden <= 600).toBe(true)
		expect(counts.Crystal >= 60 and counts.Crystal <= 140).toBe(true)
		expect(counts.Shadow >= 5 and counts.Shadow <= 35).toBe(true)
	end)
end)

describe("SpawnRules.seedOf", function()
	it("takes the server's seed, or 1 when it has none", function()
		expect(SpawnRules.seedOf({ seed = 7 })).toBe(7)
		expect(SpawnRules.seedOf({})).toBe(1)
	end)
end)

describe("SpawnRules biomes", function()
	it("keeps the Meadow spawn points of the same seed", function()
		-- The draw of sprint 2, written out: one generator of the seed, band after band, the
		-- share along the strip and then the x across it, again while it falls by a piece of the map
		-- (decision D41 of spec 003).
		local rng = Random.new(7)
		local half = STRIP.width / 2 - MEADOW.EdgeMargin
		local before, blocked = {}, SpawnRules.blocked(7, "Meadow")
		for _, band in MEADOW.Species do
			for _ = 1, band.count do
				local point
				repeat
					local along = rng:NextNumber(band.from, band.to)
					point = {
						x = rng:NextNumber(-half, half),
						z = -(STRIP.start + along * STRIP.length),
					}
				until ZoneRules.isClear(point, blocked)
				table.insert(before, { species = band.species, point = point })
			end
		end

		expect(SpawnRules.points(7, "Meadow")).toEqual(before)
	end)
end)

describe("SpawnRules in Swamp", function()
	it("draws the Swamp spawn points inside Swamp", function()
		local swamp, config = WorldLayout.biome("Swamp"), Biomes.Swamp
		local counts: { [string]: number } = {}
		for seed = 1, SEEDS do
			for _, spawn in SpawnRules.points(seed, "Swamp") do
				local along = (-spawn.point.z - swamp.start) / swamp.length
				expect(BeastRegistry.get(spawn.species).biome).toBe("Swamp")
				expect(along >= 0.2 and along <= 0.97).toBe(true)
				expect(math.abs(spawn.point.x) <= swamp.width / 2 - config.EdgeMargin).toBe(true)
				if seed == 1 then
					local rarity = BeastRegistry.get(spawn.species).rarity
					counts[rarity] = (counts[rarity] or 0) + 1
				end
			end
		end

		expect(counts).toEqual({ Common = 5, Uncommon = 3, Rare = 2, Epic = 1 })
		expect(SpawnRules.points(1, "Swamp")).never.toEqual(SpawnRules.points(1, "Meadow"))
	end)

	it("lays Swamp's four rows of potholes in its middle", function()
		local swamp, holes = WorldLayout.biome("Swamp"), Biomes.Swamp.Potholes
		local rows: { [number]: boolean } = {}
		for _, zone in SpawnRules.potholes(1, "Swamp") do
			local along = (-zone.center.z - swamp.start) / swamp.length
			rows[math.round(along * 1000)] = true
			expect(along >= 0.45 - 1e-9 and along <= 0.55 + 1e-9).toBe(true)
		end

		local rowCount = 0
		for _ in rows do
			rowCount += 1
		end
		expect(holes.Rows).toBe(4)
		expect(rowCount).toBe(4)
	end)
end)

describe("SpawnRules.mud", function()
	it("lays 7 mud pools inside Swamp and none in Meadow", function()
		local swamp, mud = WorldLayout.biome("Swamp"), assert(Biomes.Swamp.Mud, "Swamp has mud")
		local pools = SpawnRules.mud(1, "Swamp")
		for _, pool in pools do
			local along = (-pool.center.z - swamp.start) / swamp.length
			expect(along >= mud.From and along <= mud.To).toBe(true)
			-- Cut by the sides of the strip, as the potholes are.
			expect(math.abs(pool.center.x) + pool.size.x / 2 <= swamp.width / 2 + 1e-9).toBe(true)
			expect(pool.size.z).toBe(mud.Depth)
		end

		expect(#pools).toBe(7)
		expect(SpawnRules.mud(1, "Swamp")).toEqual(pools)
		expect(SpawnRules.mud(2, "Swamp")).never.toEqual(pools)
		expect(SpawnRules.mud(1, "Meadow")).toEqual({})
	end)
end)
