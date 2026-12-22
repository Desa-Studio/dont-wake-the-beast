--!strict
-- Dressing: how BiomeView covers what the server lays in a strip (its rocks, mud and potholes)
-- without moving any of it: the server's parts are still what a player bumps into and what the
-- rules measure, and what is drawn here reaches at most a stud past them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BlockKit = require(ReplicatedStorage.Shared.Config.BlockKit)
local BlockTypes = require(ReplicatedStorage.Shared.Types.Block)
local Decor = require(ReplicatedStorage.Shared.Types.Decor)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

type Block = BlockTypes.Block
type Zone = WorldLayout.Zone

local block, disc, of, turned = BlockKit.block, BlockKit.disc, BlockKit.of, BlockKit.turned
local V = Vector3.new

-- How far the mud spills past its zone, and where its tops are: under and over the server's slab.
local SPILL = 1
local SPILL_TOP = 0.08
local WET_TOP = 0.12
-- The wet patch is darker than the mud, or it reads as a dry way through, and lighter than a pothole, or
-- it reads as one.
local WET = Color3.fromRGB(78, 58, 42)
local BUBBLE = Color3.fromRGB(150, 112, 78)
-- How far the torn ground reaches past the potholes, and its top: under the mud and the potholes.
local ROUGH_MARGIN = 4
local ROUGH_TOP = 0.05
-- How many discs break each of its two long edges.
local ROUGH_DISCS = 6

-- How far inside a corner of a rock the middle of its loose chunk is.
local CHUNK_IN = 1.1

local Dressing = {}

-- The ground `part` of the map covers.
function Dressing.zoneOf(part: BasePart): Zone
	-- A pothole is a cylinder on its side: its size is read along the world.
	local size = part.CFrame:VectorToWorldSpace(part.Size):Abs()
	return {
		center = { x = part.Position.X, z = part.Position.Z },
		size = { x = size.X, z = size.Z },
	}
end

-- A boulder of a few turned blocks over the rock `part`, from the ground under its middle: it fills
-- the rock and no corner reaches a stud past its sides, so nobody bumps into thin air.
function Dressing.rock(part: BasePart, look: Decor.BiomeLook, rng: Random): { Block }
	local x, z = part.Size.X, part.Size.Z
	local top = part.Position.Y + part.Size.Y / 2
	local least = math.min(x, z)
	local lean, round = rng:NextNumber(-5, 5), least * 0.78
	local function piece(name: string, size: Vector3, y: number): Block
		local tone = look.RockColors[rng:NextInteger(1, #look.RockColors)]
		return of(block(name, size, V(0, y, 0), tone), look.RockMaterial)
	end
	local core = piece("Core", V(x * 0.96, top * 0.78, z * 0.96), top * 0.36)
	local shoulder = piece("Shoulder", V(round, top * 0.92, round), top * 0.44)
	local cap = piece("Cap", V(least * 0.75, top * 0.24, least * 0.75), top * 0.88)
	local chunk =
		BlockKit.moved(piece("Chunk", V(2.6, 2.2, 2.4), 0.6), x / 2 - CHUNK_IN, CHUNK_IN - z / 2)
	return {
		turned(core, lean, 0, -lean),
		turned(shoulder, -lean, rng:NextNumber(35, 55), lean),
		turned(cap, 3 * lean, rng:NextNumber(10, 80), 9),
		turned(chunk, 14, rng:NextNumber(20, 70), 10),
	}
end

-- The spills round the edge of the mud pool `part`, a wet patch and bubbles, from its middle.
function Dressing.mud(part: BasePart, rng: Random): { Block }
	local halfX, halfZ = part.Size.X / 2, part.Size.Z / 2
	local blocks: { Block } = {}
	-- Past each long edge twice, as shares of the way to it.
	for _, at in { { -0.75, -1 }, { 0.4, -1 }, { -0.35, 1 }, { 0.8, 1 } } do
		local size = rng:NextNumber(7, 11)
		local spill = of(disc("Spill", size, SPILL_TOP, part.Color), part.Material)
		local x = at[1] * (halfX + SPILL - size / 2)
		table.insert(blocks, BlockKit.moved(spill, x, at[2] * (halfZ + SPILL - size / 2)))
	end
	local wetAt = rng:NextNumber(-0.4, 0.4) * halfX
	table.insert(blocks, BlockKit.moved(disc("Wet", halfZ * 1.1, WET_TOP, WET), wetAt, 0))
	-- Turned on its corner and half sunk: the top of a bubble about to break.
	local bubble = block("Bubble", Vector3.one * 1.3, V(-wetAt - 3, -0.1, halfZ * 0.4), BUBBLE)
	table.insert(blocks, turned(bubble, 45, 0, 35))
	return blocks
end

-- The torn ground under the potholes `zones` of the strip `strip`, in blocks from the origin of
-- the world: a band from side to side with its long edges broken, none of them past the strip.
function Dressing.rough(
	zones: { Zone },
	look: Decor.BiomeLook,
	strip: Zone,
	rng: Random
): (Zone, { Block })
	local width = strip.size.x
	local near, far = -math.huge, math.huge
	for _, zone in zones do
		near = math.max(near, zone.center.z + zone.size.z / 2 + ROUGH_MARGIN)
		far = math.min(far, zone.center.z - zone.size.z / 2 - ROUGH_MARGIN)
	end
	local ground: Zone =
		{ center = { x = 0, z = (near + far) / 2 }, size = { x = width, z = near - far } }
	local thickness = 0.3
	local size = V(width, thickness, near - far)
	local middle = V(0, ROUGH_TOP - thickness / 2, ground.center.z)
	local blocks = { of(block("Rough", size, middle, look.RoughColor), look.RoughMaterial) }
	for _, edge in { near, far } do
		for index = 1, ROUGH_DISCS do
			local room = strip.size.z / 2 - math.abs(edge - strip.center.z)
			local across = math.min(rng:NextNumber(10, 20), 2 * room)
			local x = ((index - rng:NextNumber()) / ROUGH_DISCS - 0.5) * (width - 20)
			local spill =
				of(disc("RoughEdge", across, ROUGH_TOP - 0.02, look.RoughColor), look.RoughMaterial)
			table.insert(blocks, BlockKit.moved(spill, x, edge))
		end
	end
	return ground, blocks
end

return Dressing
