--!strict
-- HaulMap: the map of a seed for HaulSim: the beasts that sleep in each biome when the server starts,
-- each with the size Services/Beasts/Population gives it, and what slows and shakes the player: the
-- potholes, the mud and the wild beasts, where Services/Hazards and Services/WildBeasts have them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

type Zone = WorldLayout.Zone

-- A beast that sleeps in the map; a normal one has no size.
export type Sleeper = {
	read species: string,
	read point: WorldLayout.Point,
	read size: Beast.Size?,
}
-- A row of potholes across a strip, all at the same depth.
export type Row = { read near: number, read far: number, read zones: { Zone } }
export type Patrol = {
	read center: WorldLayout.Point,
	read config: Biomes.WildConfig,
	read phase: number,
}
export type Hazards = { read rows: { Row }, read mud: { Zone }, read patrols: { Patrol } }

-- The biome whose generator the server rolls every size with (Services/Beasts/Population).
local SIZE_BIOME = "Meadow"

local HaulMap = {}

-- The maps worked out so far, by seed: their beasts, by biome, and their hazards.
local asleep: { [number]: { [string]: { Sleeper } } } = {}
local known: { [number]: Hazards } = {}

-- The beasts that sleep in `biome` when the server of `seed` starts.
function HaulMap.beasts(seed: number, biome: string): { Sleeper }
	if asleep[seed] then
		return asleep[seed][biome]
	end
	local rng = SpawnRules.rngFor(seed, SIZE_BIOME, "sizes")
	local all: { [string]: { Sleeper } } = {}
	for _, name in WorldLayout.biomes() do
		all[name] = {}
		for _, spawn in SpawnRules.points(seed, name) do
			local size = SizeRules.sizeFor(rng:NextNumber())
			table.insert(all[name], { species = spawn.species, point = spawn.point, size = size })
		end
	end
	asleep[seed] = all
	return all[biome]
end

-- The hazards of the map of `seed`, but its rocks, which the player walks round.
function HaulMap.hazards(seed: number): Hazards
	if known[seed] then
		return known[seed]
	end
	local rows: { [number]: { Zone } }, map: Hazards = {}, { rows = {}, mud = {}, patrols = {} }
	for _, biome in WorldLayout.biomes() do
		for _, hole in SpawnRules.potholes(seed, biome) do
			local z = hole.center.z
			rows[z] = rows[z] or {}
			table.insert(rows[z], hole)
		end
		for _, pool in SpawnRules.mud(seed, biome) do
			table.insert(map.mud, pool)
		end
		local config = Biomes[biome].Wild
		if config then
			for index, center in SpawnRules.patrols(seed, biome) do
				local phase = (index - 1) / config.Count
				table.insert(map.patrols, { center = center, config = config, phase = phase })
			end
		end
	end
	for z, zones in rows do
		local half = zones[1].size.z / 2
		table.insert(map.rows, { near = z + half, far = z - half, zones = zones })
	end
	known[seed] = map
	return map
end

return HaulMap
