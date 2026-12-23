--!strict
-- HaulMap: what slows and shakes the player of HaulSim in the map of a seed: the potholes, the mud
-- and the wild beasts of every biome, where Services/Hazards and Services/WildBeasts have them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

type Zone = WorldLayout.Zone

-- A row of potholes across a strip, all at the same depth.
export type Row = { read near: number, read far: number, read zones: { Zone } }
export type Patrol = {
	read center: WorldLayout.Point,
	read config: Biomes.WildConfig,
	read phase: number,
}
export type Hazards = { read rows: { Row }, read mud: { Zone }, read patrols: { Patrol } }

local HaulMap = {}

-- The maps worked out so far, by seed.
local known: { [number]: Hazards } = {}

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
