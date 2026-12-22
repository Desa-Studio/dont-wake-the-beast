--!strict
-- DecorRules: where the decoration of a biome goes (R001-T069). It is only seen: it keeps off the
-- rocks, the mud, the potholes and the lanes, and nothing inside a strip may hide a sleeping beast.
-- The same numbers give the same decoration.
local WorldConfig = require(script.Parent.Parent.Config.World)
local BlockTypes = require(script.Parent.Parent.Types.Block)
local Decor = require(script.Parent.Parent.Types.Decor)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

-- What stands inside a strip is low, thin or high: under half a beast's height, much thinner than a
-- beast is wide, or over the head of whoever looks.
local LOW_TOP = 1.3
local THIN_WIDTH = 1.5
local HIGH_BOTTOM = 7
-- How many places a spot tries before it is left out.
local TRIES = 12

local DecorRules = {}

-- How far `block`, `scale` times as big, reaches from its middle along each axis as it is turned.
local function reachOf(block: BlockTypes.Block, scale: number): Vector3
	local tilt = block.Tilt or Vector3.zero
	local turn = CFrame.fromOrientation(math.rad(tilt.X), math.rad(tilt.Y), math.rad(tilt.Z))
	local half = block.Size * scale / 2
	local x, y, z = turn.XVector * half.X, turn.YVector * half.Y, turn.ZVector * half.Z
	return x:Abs() + y:Abs() + z:Abs()
end

-- How far `blocks` reach over the ground from their middle, in studs.
function DecorRules.footprint(blocks: { BlockTypes.Block }): number
	local farthest = 0
	for _, block in blocks do
		local far = block.Offset:Abs() + reachOf(block, 1)
		farthest = math.max(farthest, far.X, far.Z)
	end
	return farthest
end

-- Whether `block`, `scale` times as big, could hide a sleeping beast from a player.
function DecorRules.hides(block: BlockTypes.Block, scale: number): boolean
	local reach = reachOf(block, scale)
	local middle = block.Offset.Y * scale
	if middle + reach.Y <= LOW_TOP or middle - reach.Y >= HIGH_BOTTOM then
		return false
	end
	-- The side that shows: its two smallest measures say how thin a stick is, however it leans.
	local size = { block.Size.X * scale, block.Size.Y * scale, block.Size.Z * scale }
	table.sort(size)
	return size[2] > THIN_WIDTH
end

-- The ground of the strip of `biome`.
function DecorRules.field(biome: string): Zone
	local strip = WorldLayout.biome(biome)
	return {
		center = { x = 0, z = -(strip.start + strip.length / 2) },
		size = { x = strip.width, z = strip.length },
	}
end

-- The ground between `from` and `to` studs past the left and the right walls of `biome`. That of
-- the first biome goes on beside the plaza and the plots.
function DecorRules.sides(biome: string, from: number, to: number): { Zone }
	local strip = WorldLayout.biome(biome)
	local isFirst = WorldLayout.biomes()[1] == biome
	local near = if isFirst then WorldConfig.PlotDepth else -strip.start
	local far = -(strip.start + strip.length)
	local zones: { Zone } = {}
	for _, side in { -1, 1 } do
		table.insert(zones, {
			center = { x = side * (strip.width + from + to) / 2, z = (near + far) / 2 },
			size = { x = to - from, z = near - far },
		})
	end
	return zones
end

-- The ground between `from` and `to` studs past the end of the map at `biome`: behind the plots for
-- the first one, past the far wall for the last, nil for any other. It is `over` studs wider than
-- the strip on each side.
function DecorRules.ending(biome: string, from: number, to: number, over: number): Zone?
	local order, strip = WorldLayout.biomes(), WorldLayout.biome(biome)
	local middle: number
	if biome == order[1] then
		middle = WorldConfig.PlotDepth + (from + to) / 2
	elseif biome == order[#order] then
		middle = -(strip.start + strip.length) - (from + to) / 2
	else
		return nil
	end
	return { center = { x = 0, z = middle }, size = { x = strip.width + 2 * over, z = to - from } }
end

-- The middles of the pieces of about `length` studs that fill `line` along its longer side, and how
-- far each is from the next.
function DecorRules.along(line: Zone, length: number): ({ Point }, number)
	local alongZ = line.size.z >= line.size.x
	local whole = if alongZ then line.size.z else line.size.x
	local count = math.max(1, math.ceil(whole / length))
	local spacing = whole / count
	local points: { Point } = {}
	for index = 1, count do
		local offset = (index - 0.5) * spacing - whole / 2
		table.insert(points, {
			x = line.center.x + (if alongZ then 0 else offset),
			z = line.center.z + (if alongZ then offset else 0),
		})
	end
	return points, spacing
end

-- A place of `area` in the stretch `index` of `count` along its longer side.
local function drawAt(rng: Random, area: Zone, index: number, count: number): Point
	local along, across = (index - rng:NextNumber()) / count - 0.5, rng:NextNumber() - 0.5
	local alongZ = area.size.z >= area.size.x
	return {
		x = area.center.x + (if alongZ then across else along) * area.size.x,
		z = area.center.z + (if alongZ then along else across) * area.size.z,
	}
end

-- A place up to `spread` studs from `middle`.
local function drawNear(rng: Random, middle: Point, spread: number): Point
	local angle, away = rng:NextNumber(0, 2 * math.pi), rng:NextNumber() * spread
	return { x = middle.x + math.cos(angle) * away, z = middle.z + math.sin(angle) * away }
end

-- The first of TRIES places of `draw` that `fits`, or nil.
local function firstFit(draw: () -> Point, fits: (point: Point) -> boolean): Point?
	for _ = 1, TRIES do
		local point = draw()
		if fits(point) then
			return point
		end
	end
	return nil
end

-- Whether there are more than `room` studs from `point` to each of `zones`. It makes no table: this runs
-- for every try of every thing, against every pothole of the biome.
local function hasRoom(point: Point, zones: { Zone }, room: number): boolean
	for _, zone in zones do
		if
			math.abs(point.x - zone.center.x) <= zone.size.x / 2 + room
			and math.abs(point.z - zone.center.z) <= zone.size.z / 2 + room
		then
			return false
		end
	end
	return true
end

-- Returns where the things of `scatter` go in `area`: its spots spread along the longer side, each
-- thing with its Room clear of `taken`. One that finds no clear place in TRIES is left out.
function DecorRules.spots(
	rng: Random,
	scatter: Decor.Scatter,
	area: Zone,
	taken: { Zone }
): { Decor.Spot }
	local spots: { Decor.Spot } = {}
	for index = 1, scatter.Count do
		local middle = firstFit(function()
			return drawAt(rng, area, index, scatter.Count)
		end, function(point)
			return hasRoom(point, taken, 0)
		end)
		for item = 1, if middle then scatter.Clump else 0 do
			local prefab = scatter.Prefabs[(index + item) % #scatter.Prefabs + 1]
			local scale = rng:NextNumber(scatter.Scale[1], scatter.Scale[2])
			local place = firstFit(function()
				return drawNear(rng, middle :: Point, scatter.Spread)
			end, function(point)
				return WorldLayout.inRectangle(point, area.center, area.size)
					and hasRoom(point, taken, prefab.Room * scale)
			end)
			if place then
				local yaw = rng:NextNumber(-scatter.Turn, scatter.Turn)
				table.insert(
					spots,
					{ prefab = prefab, x = place.x, z = place.z, yaw = yaw, scale = scale }
				)
			end
		end
	end
	return spots
end

return DecorRules
