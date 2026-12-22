--!strict
-- DecorRules: where the decoration of a biome goes (R001-T069). It is only seen: it keeps off the
-- rocks, the mud, the potholes and the lanes, and nothing inside a strip may hide a sleeping beast.
-- The same numbers give the same decoration.
local WorldConfig = require(script.Parent.Parent.Config.World)
local BlockTypes = require(script.Parent.Parent.Types.Block)
local Decor = require(script.Parent.Parent.Types.Decor)
local WorldLayout = require(script.Parent.WorldLayout)
local ZoneRules = require(script.Parent.ZoneRules)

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
			return ZoneRules.isClear(point, taken)
		end)
		for item = 1, if middle then scatter.Clump else 0 do
			local prefab = scatter.Prefabs[(index + item) % #scatter.Prefabs + 1]
			local scale = rng:NextNumber(scatter.Scale[1], scatter.Scale[2])
			local blocked = ZoneRules.grown(taken, prefab.Room * scale)
			local place = firstFit(function()
				return drawNear(rng, middle :: Point, scatter.Spread)
			end, function(point)
				return WorldLayout.inRectangle(point, area.center, area.size)
					and ZoneRules.isClear(point, blocked)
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
