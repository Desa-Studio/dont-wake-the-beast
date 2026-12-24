--!strict
-- LandmarkRules: where the fixed pieces of the map (Config/Landmarks) go and what of them a character
-- walks round (spec 003). A piece past the walls of the map is only seen: nobody gets to it.
local Landmark = require(script.Parent.Parent.Types.Landmark)
local MapPiece = require(script.Parent.Parent.Types.MapPiece)
local WorldLayout = require(script.Parent.WorldLayout)
local ZoneRules = require(script.Parent.ZoneRules)

type Landmark = Landmark.Landmark

-- A solid box in the world, along its axes.
export type Box = { read center: Vector3, read size: Vector3 }

type Pieces = { [string]: MapPiece.MapPiece }
type Zone = WorldLayout.Zone

-- How far in front of a quiet piece and behind it no beast sleeps, in studs (rule 3 of the spec).
local QUIET = 30

local LandmarkRules = {}

-- Where the origin of `landmark` goes, turned as it is.
function LandmarkRules.frameOf(landmark: Landmark): CFrame
	return CFrame.new(landmark.At) * CFrame.Angles(0, landmark.Turn * math.pi / 2, 0)
end

-- Returns those of `landmarks` that the world `biomes` (Config/Biomes by default) has: all but the
-- ones past the end of its last biome.
function LandmarkRules.of(landmarks: { Landmark }, biomes: WorldLayout.BiomeTable?): { Landmark }
	local bounds = WorldLayout.bounds(biomes)
	local far = bounds.center.z - bounds.size.z / 2
	local found: { Landmark } = {}
	for _, landmark in landmarks do
		if landmark.At.Z > far then
			table.insert(found, landmark)
		end
	end
	return found
end

-- Returns the solid boxes of those of `landmarks` that stand inside the map, whose pieces are in
-- `pieces`.
function LandmarkRules.boxes(
	landmarks: { Landmark },
	pieces: Pieces,
	biomes: WorldLayout.BiomeTable?
): { Box }
	local boxes: { Box } = {}
	for _, landmark in LandmarkRules.of(landmarks, biomes) do
		if WorldLayout.isInside({ x = landmark.At.X, z = landmark.At.Z }, biomes) then
			local frame = LandmarkRules.frameOf(landmark)
			for _, solid in pieces[landmark.Piece].Solids do
				local size = frame:VectorToWorldSpace(solid.Size * landmark.Scale):Abs()
				table.insert(
					boxes,
					{ center = frame * (solid.Center * landmark.Scale), size = size }
				)
			end
		end
	end
	return boxes
end

-- Whether the ground of `zone` and the strip of `biome` meet.
local function meets(zone: Zone, biome: string): boolean
	local strip = WorldLayout.biome(biome)
	local near, far = -strip.start, -(strip.start + strip.length)
	return zone.center.z - zone.size.z / 2 < near and zone.center.z + zone.size.z / 2 > far
end

-- Returns the ground of every solid box of `landmarks`: in the strip of `biome`, or in the whole map
-- with nil.
function LandmarkRules.solids(biome: string?, landmarks: { Landmark }, pieces: Pieces): { Zone }
	local zones: { Zone } = {}
	for _, box in LandmarkRules.boxes(landmarks, pieces) do
		local zone: Zone = {
			center = { x = box.center.X, z = box.center.Z },
			size = { x = box.size.X, z = box.size.Z },
		}
		if biome == nil or meets(zone, biome) then
			table.insert(zones, zone)
		end
	end
	return zones
end

-- Returns the ground where no beast of `biome` sleeps because it would lie by a skull or on the way
-- through what stands over the path: that of each quiet piece and QUIET studs along the strip.
function LandmarkRules.quiet(biome: string, landmarks: { Landmark }, pieces: Pieces): { Zone }
	local zones: { Zone } = {}
	for _, landmark in LandmarkRules.of(landmarks) do
		local piece = pieces[landmark.Piece]
		if piece.Quiet then
			local frame = LandmarkRules.frameOf(landmark)
			local middle, size = frame * piece.Offset, frame:VectorToWorldSpace(piece.Size):Abs()
			local zone: Zone = {
				center = { x = middle.X, z = middle.Z },
				size = { x = size.X, z = size.Z + 2 * QUIET },
			}
			if meets(zone, biome) then
				table.insert(zones, zone)
			end
		end
	end
	return zones
end

-- Returns those of `landmarks` that are planted in the field of `biome`, where nothing the seed lays is
-- in the way: the pieces with Room.
function LandmarkRules.field(biome: string, landmarks: { Landmark }, pieces: Pieces): { Landmark }
	local strip = WorldLayout.biome(biome)
	local found: { Landmark } = {}
	for _, landmark in landmarks do
		local along = -landmark.At.Z - strip.start
		if pieces[landmark.Piece].Room > 0 and along >= 0 and along < strip.length then
			table.insert(found, landmark)
		end
	end
	return found
end

-- Whether `landmark` may be planted in a field where the seed laid `taken`: nothing of that lies round its
-- origin nor under what glows of it, which in a lantern hangs off to one side of its post.
function LandmarkRules.fits(landmark: Landmark, pieces: Pieces, taken: { Zone }): boolean
	local piece, frame = pieces[landmark.Piece], LandmarkRules.frameOf(landmark)
	local side = 2 * piece.Room
	local post: Zone =
		{ center = { x = landmark.At.X, z = landmark.At.Z }, size = { x = side, z = side } }
	local at, size = frame * piece.GlowOffset, frame:VectorToWorldSpace(piece.GlowSize):Abs()
	local lamp: Zone = { center = { x = at.X, z = at.Z }, size = { x = size.X, z = size.Z } }
	return ZoneRules.isApart(post, taken) and ZoneRules.isApart(lamp, taken)
end

return LandmarkRules
