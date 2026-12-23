--!strict
-- Plan: what BiomeView makes for a biome, worked out from what the server laid in it: the pieces that
-- cover its rocks and its mud, the rims of its potholes and what grows in its field where nothing of
-- that lies. The same world gets the same on every client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Clearing = require(script.Parent.Clearing)

type BiomeLook = BiomeLooks.BiomeLook
type Zone = WorldLayout.Zone

-- One piece of the map to draw: where its origin goes, how much bigger than its mesh on each axis, the
-- part of the server it covers and, if it grows in the field, the thing a beast may come to lie on.
export type Job = {
	read piece: string,
	read at: CFrame,
	read fit: Vector3?,
	read covers: BasePart?,
	read thing: Clearing.Thing?,
}

-- The lighter earth round a pothole, which goes under it.
export type Rim = { read center: Vector3, read size: Vector3, read color: Color3 }

-- What is left to make of a biome, and the things of it that a beast can lie on.
export type Made = { jobs: { Job }, rims: { Rim }, things: { Clearing.Thing } }

-- How far the rim of a pothole reaches on each side, and its top: under the pothole and over the floor.
local RIM_REACH, RIM_TOP, RIM_THICKNESS = 1, 0.07, 0.05
-- Where the origin of a pool of mud is: over the floor of the biome.
local MUD_TOP = 0.1
-- What the server lays that nothing grows on.
local HAZARDS = { "Rock", "Mud", "Pothole", "Lane" }

local Plan = {}

-- The parts of `model` by name, in an order that does not depend on how they arrived.
local function partsOf(model: Model): { [string]: { BasePart } }
	local parts: { [string]: { BasePart } } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local named = parts[child.Name] or {}
			parts[child.Name] = named
			table.insert(named, child)
		end
	end
	for _, named in parts do
		table.sort(named, function(a: BasePart, b: BasePart): boolean
			local p, q = a.Position, b.Position
			return if p.Z == q.Z then p.X < q.X else p.Z < q.Z
		end)
	end
	return parts
end

-- The piece of `names` whose mesh is nearest to `wide` studs across.
local function nearest(names: { string }, wide: number): string
	local best, least = names[1], math.huge
	for _, name in names do
		local size = MapPieces[name].Size
		local off = math.abs((size.X + size.Z) / 2 - wide)
		if off < least then
			best, least = name, off
		end
	end
	return best
end

-- The boulder over the rock `part`: it fills its sides and ends at its top.
local function rockJob(part: BasePart, look: BiomeLook): Job
	local size, at = part.Size, part.Position
	local name = nearest(look.Rocks, (size.X + size.Z) / 2)
	local piece = MapPieces[name]
	local top = piece.Offset.Y + piece.Size.Y / 2
	return {
		piece = name,
		at = CFrame.new(at.X, 0, at.Z),
		fit = Vector3.new(size.X / piece.Size.X, (at.Y + size.Y / 2) / top, size.Z / piece.Size.Z),
		covers = part,
	}
end

-- The pool over the mud `part`, narrower where a wall cuts it.
local function mudJob(part: BasePart, name: string): Job
	local size, at, mesh = part.Size, part.Position, MapPieces[name].Size
	return {
		piece = name,
		at = CFrame.new(at.X, MUD_TOP, at.Z),
		fit = Vector3.new(size.X / mesh.X, 1, size.Z / mesh.Z),
		covers = part,
	}
end

local function rimOf(hole: BasePart, look: BiomeLook): Rim
	local at, size = hole.Position, hole.Size
	return {
		center = Vector3.new(at.X, RIM_TOP - RIM_THICKNESS / 2, at.Z),
		size = Vector3.new(size.X + 2 * RIM_REACH, RIM_THICKNESS, size.Z + 2 * RIM_REACH),
		color = look.Rim,
	}
end

-- Plants what grows in the field of `biome`, but for what would stand on something of `taken`.
local function plant(biome: string, taken: { Zone }, jobs: { Job }, things: { Clearing.Thing })
	for _, landmark in LandmarkRules.field(biome, Landmarks, MapPieces) do
		local x, z, room = landmark.At.X, landmark.At.Z, MapPieces[landmark.Piece].Room
		local ground: Zone = { center = { x = x, z = z }, size = { x = 2 * room, z = 2 * room } }
		if ZoneRules.isApart(ground, taken) then
			local thing: Clearing.Thing = { x = x, z = z, room = room, parts = {}, beasts = 0 }
			table.insert(things, thing)
			table.insert(jobs, {
				piece = landmark.Piece,
				at = LandmarkRules.frameOf(landmark),
				thing = thing,
			})
		end
	end
end

-- Returns what to make for the biome `model`, whose rocks, mud, potholes and lanes the server has laid,
-- in the look `look`.
function Plan.of(model: Model, look: BiomeLook): Made
	local parts = partsOf(model)
	local jobs: { Job }, rims: { Rim }, things: { Clearing.Thing } = {}, {}, {}
	if #look.Rocks > 0 then
		for _, rock in parts.Rock or {} do
			table.insert(jobs, rockJob(rock, look))
		end
	end
	local mud = look.Mud
	if mud then
		for _, pool in parts.Mud or {} do
			table.insert(jobs, mudJob(pool, mud))
		end
	end
	for _, hole in parts.Pothole or {} do
		table.insert(rims, rimOf(hole, look))
	end
	local taken: { Zone } = {}
	for _, hazard in HAZARDS do
		for _, part in parts[hazard] or {} do
			table.insert(taken, {
				center = { x = part.Position.X, z = part.Position.Z },
				size = { x = part.Size.X, z = part.Size.Z },
			})
		end
	end
	plant(model.Name, taken, jobs, things)
	return { jobs = jobs, rims = rims, things = things }
end

return Plan
