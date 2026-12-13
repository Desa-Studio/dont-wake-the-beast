--!strict
-- SpawnRules: where the beasts of a biome sleep and where its potholes are, from a seed. Along a
-- strip, a share of its length counts from the plaza; across it, x = 0 is the middle.
local Biomes = require(script.Parent.Parent.Config.Biomes)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone
type BiomeConfig = Biomes.BiomeConfig

export type Spawn = { read species: string, read point: Point }

-- How many points respawnPoint draws before it gives up: with a band far wider than
-- RespawnShift, the first one almost always fits.
local RESPAWN_TRIES = 64

local SpawnRules = {}

local function configOf(biome: string): BiomeConfig
	local config = Biomes[biome]
	if not config then
		error(`biome "{biome}" has no spawn configuration`, 3)
	end
	return config
end

-- The point `along` of the strip's length from the plaza and `x` across it.
local function pointAt(strip: WorldLayout.Biome, along: number, x: number): Point
	return { x = x, z = -(strip.start + along * strip.length) }
end

-- A random point of `band`, at least EdgeMargin from the sides of the strip.
local function drawPoint(
	rng: Random,
	config: BiomeConfig,
	band: Biomes.SpawnBand,
	strip: WorldLayout.Biome
): Point
	local half = strip.width / 2 - config.EdgeMargin
	return pointAt(strip, rng:NextNumber(band.from, band.to), rng:NextNumber(-half, half))
end

-- Returns where every beast of `biome` sleeps at the start: `count` of each species of
-- Config/Biomes, each inside its band. The same seed gives the same points.
function SpawnRules.points(seed: number, biome: string): { Spawn }
	local config, strip = configOf(biome), WorldLayout.biome(biome)
	local rng = Random.new(seed)
	local spawns: { Spawn } = {}
	for _, band in config.Species do
		for _ = 1, band.count do
			table.insert(
				spawns,
				{ species = band.species, point = drawPoint(rng, config, band, strip) }
			)
		end
	end
	return spawns
end

local function bandOf(config: BiomeConfig, species: string, biome: string): Biomes.SpawnBand
	for _, band in config.Species do
		if band.species == species then
			return band
		end
	end
	error(`species "{species}" has no band in biome "{biome}"`, 3)
end

-- Returns a new point for a beast of `species` inside its band, RespawnShift or more from
-- `previous`. Throws for a species without a band in `biome`.
function SpawnRules.respawnPoint(
	rng: Random,
	species: string,
	biome: string,
	previous: Point
): Point
	local config, strip = configOf(biome), WorldLayout.biome(biome)
	local band = bandOf(config, species, biome)
	for _ = 1, RESPAWN_TRIES do
		local point = drawPoint(rng, config, band, strip)
		if
			math.sqrt((point.x - previous.x) ^ 2 + (point.z - previous.z) ^ 2)
			>= config.RespawnShift
		then
			return point
		end
	end
	error(`no point of the band of "{species}" is {config.RespawnShift} studs from the last`, 2)
end

-- Returns the potholes of `biome`: Rows rows spread evenly from From to To of the strip's length,
-- in pairs. The seed picks where the first row of each pair starts; the second is shifted half
-- a period, so the pair covers the whole width. Centers stay at least EdgeMargin from the sides
-- and the start of a row moves less than one period, so every row holds the same number of
-- potholes. The same seed gives the same potholes.
function SpawnRules.potholes(seed: number, biome: string): { Zone }
	local config, strip = configOf(biome), WorldLayout.biome(biome)
	local holes = config.Potholes
	local period = holes.Width + holes.Gap
	local half = strip.width / 2 - config.EdgeMargin
	local size = { x = holes.Width, z = holes.Depth }
	local rng = Random.new(seed)
	local potholes: { Zone } = {}
	local offset = 0
	for row = 1, holes.Rows do
		local along = holes.From + (holes.To - holes.From) * (row - 1) / (holes.Rows - 1)
		offset = if row % 2 == 1 then rng:NextNumber(0, period) else (offset + period / 2) % period
		for k = 0, math.floor(2 * half / period) - 1 do
			local center = pointAt(strip, along, -half + offset + k * period)
			table.insert(potholes, { center = center, size = size })
		end
	end
	return potholes
end

return SpawnRules
