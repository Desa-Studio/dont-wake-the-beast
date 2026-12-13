--!strict
-- WorldLayout: where each plot, the plaza and the biomes are, in numbers only. The row of plots
-- runs along X with its front edge on z = 0 and its back on z = PlotDepth; the plaza and then the
-- biomes lie in front, towards the smaller z.
local Config = require(script.Parent.Parent.Config.World)

export type Point = { read x: number, read z: number }

-- A rectangle on the ground: its center and its size.
export type Zone = { read center: Point, read size: Point }

export type Plot = {
	-- The center of the plot.
	read origin: Point,
	-- The pen, the delivery zone and the treadmill spot are rectangles: a center and a size.
	read pen: Point,
	read penSize: Point,
	read delivery: Zone,
	-- Where the owner collects the coins of the pen, beside the delivery zone (decision D62).
	read plate: Zone,
	read treadmill: Point,
	read treadmillSize: Point,
	-- Where the owner's cart stands parked: at the depth of the treadmill, to its left (D77).
	read cart: Point,
	read cartSize: Point,
	read sign: Point,
	read spawn: Point,
}

-- A strip in front of the plaza: `start` is how far its near edge is from the front of the row.
export type Biome = { read start: number, read length: number, read width: number }

local WorldLayout = {}

-- How far from the front edge of a plot each of its spots is, as a share of the plot's depth.
local SPAWN_DEPTH = 0.1
local TREADMILL_DEPTH = 0.3
local DELIVERY_DEPTH = 0.5
local PEN_DEPTH = 0.75
-- The size of each zone, as shares of the plot's width and depth. From front to back they take
-- 0.2..0.4, 0.44..0.56 and 0.57..0.93 of the depth, so they never touch, whatever the plot's size.
local TREADMILL_SHARE: Point = { x = 0.15, z = 0.2 }
local DELIVERY_SHARE: Point = { x = 0.6, z = 0.12 }
local PEN_SHARE: Point = { x = 0.65, z = 0.36 }
-- The collect plate sits at the depth of the delivery zone, to its right: the zone reaches 0.3 of
-- the width from the middle, and the plate takes 0.325..0.475 of it.
local PLATE_RIGHT = 0.4
local PLATE_SHARE: Point = { x = 0.15, z = 0.12 }
-- The parked cart stands at the depth of the treadmill, this far to its left as a share of the
-- width: it takes -0.4..-0.2 of the width from the middle, and the treadmill -0.075..0.075.
local CART_LEFT = 0.3
local CART_SHARE: Point = { x = 0.2, z = 0.25 }
-- The sign stands on the front edge, this far in from the left side and from the front.
local SIGN_INSET = 4
local SIGN_FRONT = 2

-- Returns the layout of plot `index`, from 1 on the left to PlotCount on the right.
function WorldLayout.plot(index: number): Plot
	if index % 1 ~= 0 or index < 1 or index > Config.PlotCount then
		error(`plot {index} does not exist: the row has 1..{Config.PlotCount}`, 2)
	end
	local x = (index - (Config.PlotCount + 1) / 2) * (Config.PlotWidth + Config.PlotGap)
	local function spot(depth: number): Point
		return { x = x, z = Config.PlotDepth * depth }
	end
	local function sized(share: Point): Point
		return { x = Config.PlotWidth * share.x, z = Config.PlotDepth * share.z }
	end
	return {
		origin = { x = x, z = Config.PlotDepth / 2 },
		pen = spot(PEN_DEPTH),
		penSize = sized(PEN_SHARE),
		delivery = { center = spot(DELIVERY_DEPTH), size = sized(DELIVERY_SHARE) },
		plate = {
			center = {
				x = x + Config.PlotWidth * PLATE_RIGHT,
				z = Config.PlotDepth * DELIVERY_DEPTH,
			},
			size = sized(PLATE_SHARE),
		},
		treadmill = spot(TREADMILL_DEPTH),
		treadmillSize = sized(TREADMILL_SHARE),
		cart = { x = x - Config.PlotWidth * CART_LEFT, z = Config.PlotDepth * TREADMILL_DEPTH },
		cartSize = sized(CART_SHARE),
		sign = { x = x - Config.PlotWidth / 2 + SIGN_INSET, z = SIGN_FRONT },
		spawn = spot(SPAWN_DEPTH),
	}
end

-- Returns the spots where the beasts of the pen of plot `index` are shown: PenColumns × PenRows
-- points in a grid inside the pen, each in the middle of its cell, row after row from the front.
function WorldLayout.penSpots(index: number): { Point }
	local plot = WorldLayout.plot(index)
	local cellX, cellZ = plot.penSize.x / Config.PenColumns, plot.penSize.z / Config.PenRows
	local left, front = plot.pen.x - plot.penSize.x / 2, plot.pen.z - plot.penSize.z / 2
	local spots: { Point } = {}
	for row = 1, Config.PenRows do
		for column = 1, Config.PenColumns do
			table.insert(spots, {
				x = left + (column - 0.5) * cellX,
				z = front + (row - 0.5) * cellZ,
			})
		end
	end
	return spots
end

-- Returns how wide the row of plots is, gaps included: PlotCount · (PlotWidth + PlotGap).
function WorldLayout.rowWidth(): number
	return Config.PlotCount * (Config.PlotWidth + Config.PlotGap)
end

-- How wide the plaza and the strips are: as the row of plots, or StripWidth if that is wider.
local function fieldWidth(): number
	return math.max(WorldLayout.rowWidth(), Config.StripWidth)
end

-- Returns the strip of biome `name`. Meadow is the first one, right after the plaza.
function WorldLayout.biome(name: string): Biome
	if name ~= "Meadow" then
		error(`biome "{name}" does not exist in this world`, 2)
	end
	return { start = Config.PlazaDepth, length = Config.MeadowLength, width = fieldWidth() }
end

-- Returns the ground a player may walk on: from the back of the row (z = PlotDepth) to the far
-- end of Meadow, and from side to side of the row.
function WorldLayout.bounds(): Zone
	local far = -(Config.PlazaDepth + Config.MeadowLength)
	return {
		center = { x = 0, z = (Config.PlotDepth + far) / 2 },
		size = { x = fieldWidth(), z = Config.PlotDepth - far },
	}
end

-- Whether `point` is inside the rectangle of `size` around `center`, edges included.
function WorldLayout.inRectangle(point: Point, center: Point, size: Point): boolean
	return math.abs(point.x - center.x) <= size.x / 2 and math.abs(point.z - center.z) <= size.z / 2
end

return WorldLayout
