--!strict
-- Ground: what the kids of tests/playtest find on the map of a server: what is solid, which all of them
-- walk round, and the potholes and the mud, which those who look where they go step round with a beast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local PathRules = require(ReplicatedStorage.Shared.Rules.PathRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)

type Point = WorldLayout.Point

export type Ground = { read solid: { PathRules.Block }, read rough: { WorldLayout.Zone } }

-- How far they pass from what is solid, in studs: past the margin of a rock.
local ROOM = 2
-- How far from a pothole or a pool they step.
local STEP_ROOM = 0.5
-- How far ahead they look, in studs along the map.
local AHEAD = 24

local Ground = {}

-- The ground of the server of `seed`.
function Ground.of(seed: number): Ground
	local solid = LandmarkRules.solids(nil, Landmarks, MapPieces)
	local rough = {}
	for _, biome in WorldLayout.biomes() do
		for _, zone in SpawnRules.rocks(seed, biome) do
			table.insert(solid, zone)
		end
		for _, zones in { SpawnRules.potholes(seed, biome), SpawnRules.mud(seed, biome) } do
			table.move(ZoneRules.grown(zones, STEP_ROOM / 2), 1, #zones, #rough + 1, rough)
		end
	end
	return { solid = PathRules.blocks(solid, ROOM), rough = rough }
end

-- The first of `zones` that a step from `from` to `to` walks into; nil when it is clear.
local function hit(zones: { WorldLayout.Zone }, from: Point, to: Point): WorldLayout.Zone?
	local index = ZoneRules.entered(from, to, zones, {})[1]
	return if index then zones[index] else nil
end

-- Where a step of `ground` from `from` that wants to get to `to` ends, `length` studs away at most: there,
-- if nothing rough is in between; if not, straight ahead or beside what is in the way.
function Ground.step(ground: Ground, from: Point, to: Point, length: number): Point
	local near: { WorldLayout.Zone } = {}
	for _, zone in ground.rough do
		if math.abs(zone.center.z - from.z) < AHEAD then
			table.insert(near, zone)
		end
	end
	local zone = hit(near, from, to)
	if zone == nil then
		return to
	end
	local ahead: Point =
		{ x = from.x, z = from.z + math.clamp(length * math.sign(to.z - from.z), -length, length) }
	zone = hit(near, from, ahead)
	if zone == nil then
		return ahead
	end
	local side = if from.x < zone.center.x then -1 else 1
	local edge = zone.center.x + side * (zone.size.x / 2 + STEP_ROOM)
	return { x = from.x + math.clamp(edge - from.x, -length, length), z = from.z }
end

return Ground
