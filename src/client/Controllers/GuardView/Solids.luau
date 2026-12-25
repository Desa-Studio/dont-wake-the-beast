--!strict
-- Solids: the ground of what a mother does not go through when she comes out beside a player: the fixed
-- pieces of the map (Config/Landmarks), the walls around it, and the rocks the server lays in each biome.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

type Zone = WorldLayout.Zone

-- How deep the walls count, in studs: nothing is past them.
local WALL_STUDS = 20
local BIOME_TAG, ROCK = "Biome", "Rock"
-- Nothing farther than this from the player, to its edge, is near her.
local REACH = 40

local Solids = {}

-- Those of the map never change.
local fixed: { Zone }? = nil

local function fixedOnes(): { Zone }
	local all = LandmarkRules.solids(nil, Landmarks, MapPieces)
	for _, wall in WorldLayout.walls(WALL_STUDS) do
		table.insert(all, wall)
	end
	return all
end

-- What stands near `at` now, in a new list. It goes over the whole map: a few times per second is enough.
function Solids.near(at: Vector3): { Zone }
	local all = fixed or fixedOnes()
	fixed = all
	local found: { Zone } = {}
	local function add(zone: Zone)
		local x = math.abs(at.X - zone.center.x) - zone.size.x / 2
		local z = math.abs(at.Z - zone.center.z) - zone.size.z / 2
		if x < REACH and z < REACH then
			table.insert(found, zone)
		end
	end
	for _, zone in all do
		add(zone)
	end
	for _, biome in CollectionService:GetTagged(BIOME_TAG) do
		for _, part in biome:GetChildren() do
			if part.Name == ROCK and part:IsA("BasePart") then
				local place, size = part.Position, part.Size
				add({ center = { x = place.X, z = place.Z }, size = { x = size.X, z = size.Z } })
			end
		end
	end
	return found
end

return Solids
