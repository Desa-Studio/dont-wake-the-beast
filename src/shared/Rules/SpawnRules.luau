--!strict
-- SpawnRules: where the beasts of a biome sleep, which mutation each one is born with, and where
-- its potholes, its mud, its rocks and its wild beasts are, from a seed. Along a strip, a share of
-- its length counts from the plaza; across it, x = 0 is the middle.
local Biomes = require(script.Parent.Parent.Config.Biomes)
local Landmarks = require(script.Parent.Parent.Config.Landmarks)
local MapPieces = require(script.Parent.Parent.Config.MapPieces)
local Mutations = require(script.Parent.Parent.Config.Mutations)
local Beast = require(script.Parent.Parent.Types.Beast)
local LandmarkRules = require(script.Parent.LandmarkRules)
local WorldLayout = require(script.Parent.WorldLayout)
local ZoneRules = require(script.Parent.ZoneRules)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone
type BiomeConfig = Biomes.BiomeConfig

export type Spawn = { read species: string, read point: Point }

-- What a new point keeps away from: the last one, and the `blocked` zones of its biome.
export type Avoid = { read previous: Point, read blocked: { Zone } }

-- How many points a draw takes before it gives up: with a band far wider than RespawnShift and
-- than what is blocked in it, the first one almost always fits.
local DRAW_TRIES = 64
-- How deep the ground a wild beast runs over is, in studs: its body and a little more.
local LANE_DEPTH = 10
-- How far from the edge of a rock, of a patrol or of what is solid of the map a beast sleeps, in studs:
-- a player gets round it, and a wild beast does not reach whoever captures it (Config/Trip.RamReach).
-- The rocks and the patrols keep as far from what is solid of the map; the mud may touch it.
local SLEEP_ROOM = 4
-- The seed of a server that was given none (decision D53).
local DEFAULT_SEED = 1
-- What rngFor adds to the seed for each biome and for each kind of thing it places, so that every
-- pair draws its own numbers and Meadow's spawns and potholes keep the seed as it is.
local BIOME_SALT: { [string]: number } =
	{ Meadow = 0, Swamp = 1000, Canyon = 2000, Frost = 3000, Volcano = 4000 }
table.freeze(BIOME_SALT)
local KIND_SALT: { [string]: number } =
	{ spawns = 0, mud = 101, rocks = 202, patrols = 303, sizes = 404, strays = 505 }
table.freeze(KIND_SALT)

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

-- Returns a generator for the things of `kind` (spawns, mud, rocks, patrols, sizes or strays) in `biome`,
-- seeded with `seed` plus the salts of both. Throws for a biome or a kind without a salt.
function SpawnRules.rngFor(seed: number, biome: string, kind: string): Random
	local biomeSalt, kindSalt = BIOME_SALT[biome], KIND_SALT[kind]
	if biomeSalt == nil or kindSalt == nil then
		error(`no generator for the {kind} of biome "{biome}"`, 2)
	end
	return Random.new(seed + biomeSalt + kindSalt)
end

-- Returns a random point of the strip of `biome` between the shares `from` and `to` of its length
-- and at least EdgeMargin from its sides: first the share along, then the x across.
function SpawnRules.drawIn(rng: Random, biome: string, from: number, to: number): Point
	local config, strip = configOf(biome), WorldLayout.biome(biome)
	local half = strip.width / 2 - config.EdgeMargin
	return pointAt(strip, rng:NextNumber(from, to), rng:NextNumber(-half, half))
end

-- As drawIn over the shares of `band`, but draws again until the point is in none of `zones`: with
-- SpawnRules.blocked, clear of the rocks and the patrols of `biome`. Throws when DRAW_TRIES points
-- were all in one.
function SpawnRules.drawClear(
	rng: Random,
	biome: string,
	band: { read from: number, read to: number },
	zones: { Zone }
): Point
	for _ = 1, DRAW_TRIES do
		local point = SpawnRules.drawIn(rng, biome, band.from, band.to)
		if ZoneRules.isClear(point, zones) then
			return point
		end
	end
	error(`no clear point of "{biome}" between {band.from} and {band.to}`, 3)
end

-- What the fixed pieces of the map (Config/Landmarks) take of each biome: worked out once, as they are
-- the same for every seed.
local SOLIDS: { [string]: { Zone } } = {}
local QUIET: { [string]: { Zone } } = {}
for _, biome in WorldLayout.biomes() do
	SOLIDS[biome] = LandmarkRules.solids(biome, Landmarks, MapPieces)
	QUIET[biome] = LandmarkRules.quiet(biome, Landmarks, MapPieces)
end
table.freeze(SOLIDS)
table.freeze(QUIET)

-- The ground of `biome` that is solid of the map, `room` studs wider on each side.
local function solids(biome: string, room: number): { Zone }
	return ZoneRules.grown(SOLIDS[biome], room)
end

-- Returns the first zone of `draw` that shares no ground with any of `fixed`. Throws when DRAW_TRIES in a
-- row did: what is solid of `biome` leaves no room.
local function drawApart(biome: string, fixed: { Zone }, draw: () -> Zone): Zone
	for _ = 1, DRAW_TRIES do
		local zone = draw()
		if ZoneRules.isApart(zone, fixed) then
			return zone
		end
	end
	error(`no room in "{biome}" clear of what is solid of the map`, 3)
end

-- Returns the middle of the patrol of each wild beast of `biome` (decision D80), or none for a
-- biome without Wild: Count of them, one in each of as many equal stretches between From and To of
-- the strip's length, and each whole patrol at least EdgeMargin from the sides. The same seed
-- gives the same patrols.
function SpawnRules.patrols(seed: number, biome: string): { Point }
	local config = configOf(biome)
	local wild = config.Wild
	if wild == nil then
		return {}
	end
	local half = WorldLayout.biome(biome).width / 2 - config.EdgeMargin
	local rng = SpawnRules.rngFor(seed, biome, "patrols")
	local stretch = (wild.To - wild.From) / wild.Count
	local fixed = solids(biome, SLEEP_ROOM)
	local patrols: { Point } = {}
	for index = 1, wild.Count do
		local from = wild.From + (index - 1) * stretch
		table.insert(
			patrols,
			drawApart(biome, fixed, function(): Zone
				local point = SpawnRules.drawIn(rng, biome, from, from + stretch)
				-- Brought in from the sides by the half of the patrol that goes past its middle.
				local center = { x = point.x * (half - wild.Length / 2) / half, z = point.z }
				return { center = center, size = { x = wild.Length + LANE_DEPTH, z = LANE_DEPTH } }
			end).center
		)
	end
	return patrols
end

-- Returns the ground each wild beast of `biome` runs over, or none for a biome without Wild.
function SpawnRules.lanes(seed: number, biome: string): { Zone }
	local wild = configOf(biome).Wild
	local zones: { Zone } = {}
	for _, center in SpawnRules.patrols(seed, biome) do
		local length = if wild then wild.Length else 0
		table.insert(zones, { center = center, size = { x = length + LANE_DEPTH, z = LANE_DEPTH } })
	end
	return zones
end

-- Returns the rocks of `biome` (decision D80), or none for a biome without Rocks: Count of them,
-- each side from MinSize to MaxSize, between From and To of the strip's length and out of the way
-- of its wild beasts. The same seed gives the same rocks.
function SpawnRules.rocks(seed: number, biome: string): { Zone }
	local rocks = configOf(biome).Rocks
	if rocks == nil then
		return {}
	end
	local rng = SpawnRules.rngFor(seed, biome, "rocks")
	local taken = ZoneRules.grown(SpawnRules.lanes(seed, biome), rocks.MaxSize / 2)
	local fixed = solids(biome, rocks.MaxSize / 2 + SLEEP_ROOM)
	table.move(fixed, 1, #fixed, #taken + 1, taken)
	local band = { from = rocks.From, to = rocks.To }
	local zones: { Zone } = {}
	for _ = 1, rocks.Count do
		local size = {
			x = rng:NextNumber(rocks.MinSize, rocks.MaxSize),
			z = rng:NextNumber(rocks.MinSize, rocks.MaxSize),
		}
		table.insert(zones, { center = SpawnRules.drawClear(rng, biome, band, taken), size = size })
	end
	return zones
end

-- Returns the ground nobody walks through in `biome`: its rocks and what is solid of the map.
function SpawnRules.solids(seed: number, biome: string): { Zone }
	local zones, fixed = SpawnRules.rocks(seed, biome), SOLIDS[biome]
	return table.move(fixed, 1, #fixed, #zones + 1, zones)
end

-- Returns where no beast of `biome` may sleep: its rocks, the ground of its wild beasts and what is
-- solid of the map, with SLEEP_ROOM around each, and what lies by the skulls and by what stands over the
-- path (LandmarkRules.quiet).
function SpawnRules.blocked(seed: number, biome: string): { Zone }
	local zones = SpawnRules.rocks(seed, biome)
	local ground = SpawnRules.lanes(seed, biome)
	table.move(ground, 1, #ground, #zones + 1, zones)
	local blocked = ZoneRules.grown(zones, SLEEP_ROOM)
	local fixed, quiet = solids(biome, SLEEP_ROOM), QUIET[biome]
	table.move(fixed, 1, #fixed, #blocked + 1, blocked)
	return table.move(quiet, 1, #quiet, #blocked + 1, blocked)
end

-- Returns where every beast of `biome` sleeps at the start: `count` of each species of
-- Config/Biomes, each inside its band and in none of the zones of `blocked`. The same seed gives
-- the same points.
function SpawnRules.points(seed: number, biome: string): { Spawn }
	local config = configOf(biome)
	local blocked = SpawnRules.blocked(seed, biome)
	local rng = SpawnRules.rngFor(seed, biome, "spawns")
	local spawns: { Spawn } = {}
	for _, band in config.Species do
		for _ = 1, band.count do
			local point = SpawnRules.drawClear(rng, biome, band, blocked)
			table.insert(spawns, { species = band.species, point = point })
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
-- `avoid.previous` and in none of `avoid.blocked`. Throws for a species without a band in `biome`.
function SpawnRules.respawnPoint(rng: Random, species: string, biome: string, avoid: Avoid): Point
	local config, previous = configOf(biome), avoid.previous
	local band = bandOf(config, species, biome)
	for _ = 1, DRAW_TRIES do
		local point = SpawnRules.drawClear(rng, biome, band, avoid.blocked)
		if
			math.sqrt((point.x - previous.x) ^ 2 + (point.z - previous.z) ^ 2)
			>= config.RespawnShift
		then
			return point
		end
	end
	error(`no point of the band of "{species}" is {config.RespawnShift} studs from the last`, 2)
end

-- Returns the mutation a beast is born with for `roll`, a number from 0 to 1: the rarest first,
-- each one below the sum of its Chance and those of the rarer ones (decision D67), or nil above
-- them all. Every Chance counts `factor` times: 1, but after a Golden Moon and in the Golden Hour (NightRules.mutationFactor).
function SpawnRules.mutationFor(roll: number, factor: number?): Beast.Mutation?
	local below = 0
	for index = #Beast.Mutations, 1, -1 do
		local mutation = Beast.Mutations[index]
		below += Mutations[mutation].Chance * (factor or 1)
		if roll < below then
			return mutation
		end
	end
	return nil
end

-- Rolls the mutation of a beast that is born now, with the server's generator `rng` and `factor` times
-- the chance of each one.
function SpawnRules.rollMutation(rng: Random, factor: number?): Beast.Mutation?
	return SpawnRules.mutationFor(rng:NextNumber(), factor)
end

-- Returns how deep in the world the middle of each row of potholes of `biome` is, from the plaza.
function SpawnRules.potholeRows(biome: string): { number }
	local holes, strip = configOf(biome).Potholes, WorldLayout.biome(biome)
	local rows: { number } = {}
	for row = 1, holes.Rows do
		local along = holes.From + (holes.To - holes.From) * (row - 1) / (holes.Rows - 1)
		table.insert(rows, -(strip.start + along * strip.length))
	end
	return rows
end

-- Returns the potholes of `biome`: Rows rows spread evenly from From to To of the strip's length,
-- in pairs. A row is one pothole every Width + Gap studs, from wall to wall; the seed picks where
-- the first row of each pair starts and the second is shifted half a period, so the pair covers
-- the whole width. The potholes at the ends of a row are cut by the sides of the strip, so they
-- can be narrower (decision D60). The same seed gives the same potholes.
function SpawnRules.potholes(seed: number, biome: string): { Zone }
	local config, strip = configOf(biome), WorldLayout.biome(biome)
	local holes = config.Potholes
	if holes.Rows < 2 then
		error(`biome "{biome}" needs 2 or more rows of potholes, has {holes.Rows}`, 2)
	end
	local period, half, edge = holes.Width + holes.Gap, holes.Width / 2, strip.width / 2
	local rng = SpawnRules.rngFor(seed, biome, "spawns")
	local potholes: { Zone } = {}
	local offset = 0
	for row, z in SpawnRules.potholeRows(biome) do
		offset = if row % 2 == 1 then rng:NextNumber(0, period) else (offset + period / 2) % period
		-- The pothole at x = -edge + offset + k · period, for every k that reaches into the strip.
		local first = math.floor(-(offset + half) / period) + 1
		local last = math.ceil((2 * edge - offset + half) / period) - 1
		for k = first, last do
			local x = -edge + offset + k * period
			local left, right = math.max(x - half, -edge), math.min(x + half, edge)
			local size = { x = right - left, z = holes.Depth }
			table.insert(potholes, { center = { x = (left + right) / 2, z = z }, size = size })
		end
	end
	return potholes
end

-- Returns the mud pools of `biome` (decision D80), or none for a biome without Mud: Count pools of
-- Width by Depth, each centred on a point drawIn gives between From and To of the strip's length,
-- from its own generator. A pool that reaches past a side of the strip is cut there, as the
-- potholes are, so no mud lies beyond the walls. The same seed gives the same pools.
function SpawnRules.mud(seed: number, biome: string): { Zone }
	local mud = configOf(biome).Mud
	if mud == nil then
		return {}
	end
	local edge = WorldLayout.biome(biome).width / 2
	local rng = SpawnRules.rngFor(seed, biome, "mud")
	local fixed = solids(biome, 0)
	local pools: { Zone } = {}
	for _ = 1, mud.Count do
		table.insert(
			pools,
			drawApart(biome, fixed, function(): Zone
				local center = SpawnRules.drawIn(rng, biome, mud.From, mud.To)
				local left = math.max(center.x - mud.Width / 2, -edge)
				local right = math.min(center.x + mud.Width / 2, edge)
				return {
					center = { x = (left + right) / 2, z = center.z },
					size = { x = right - left, z = mud.Depth },
				}
			end)
		)
	end
	return pools
end

-- Returns the seed the server's randomness starts from: `deps.seed`, or 1 when it has none, as in
-- the tests (decision D53). Every module that draws from the seed asks here.
function SpawnRules.seedOf(deps: { read seed: number? }): number
	return deps.seed or DEFAULT_SEED
end

return SpawnRules
