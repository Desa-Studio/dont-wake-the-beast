--!strict
-- WorldLayout: where each plot, the plaza and the biomes are, in numbers only. The row of plots
-- runs along X with its front edge on z = 0 and its back on z = PlotDepth; the plaza and then the
-- biomes lie in front, towards the smaller z, one strip after the other in Config/World.BiomeOrder
-- (decision D78). A biome that Config/Biomes lacks has no strip: the next one takes its place. The
-- plaza is as wide as the row and the strips are narrower, so the map is two rectangles.
local Biomes = require(script.Parent.Parent.Config.Biomes)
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
	-- Where on it the runner is put: on its belt, a little behind the middle.
	read runner: Point,
	-- Where the owner's cart stands parked: beside the treadmill, to its left (D77).
	read cart: Point,
	read cartSize: Point,
	read sign: Point,
	read spawn: Point,
}

-- A strip in front of the plaza: `start` is how far its near edge is from the front of the row.
export type Biome = { read start: number, read length: number, read width: number }

-- The biomes a world has, by name: Config/Biomes in the game, a smaller table in a test.
export type BiomeTable = { [string]: Biomes.BiomeConfig }

local WorldLayout = {}

-- How far from the front edge of a plot each of its spots is, as a share of the plot's depth.
local SPAWN_DEPTH = 0.1
local TREADMILL_DEPTH = 0.29
local RUNNER_DEPTH = 0.3
local CART_DEPTH = 0.3
local DELIVERY_DEPTH = 0.5
local PEN_DEPTH = 0.76
-- The size of each zone, as shares of the plot's width and depth. From front to back they take
-- 0.15..0.43, 0.44..0.56 and 0.565..0.955 of the depth, so they never touch, whatever the plot's size.
local TREADMILL_SHARE: Point = { x = 0.225, z = 0.28 }
local DELIVERY_SHARE: Point = { x = 0.6, z = 0.12 }
local PEN_SHARE: Point = { x = 0.65, z = 0.39 }
-- The collect plate sits at the depth of the delivery zone, to its right: the zone reaches 0.3 of
-- the width from the middle, and the plate takes 0.325..0.475 of it.
local PLATE_RIGHT = 0.4
local PLATE_SHARE: Point = { x = 0.15, z = 0.12 }
-- The parked cart stands beside the treadmill, this far to its left as a share of the width: it takes
-- -0.4..-0.2 of the width from the middle, and the treadmill -0.1125..0.1125.
local CART_LEFT = 0.3
local CART_SHARE: Point = { x = 0.2, z = 0.25 }
-- How far past their edge the ground beside the strips starts: inRectangle counts edges as inside.
local PAST_EDGE = 1e-6
-- How thick the gate of a biome is along the strip, in studs: it stands just inside the biome.
local GATE_THICKNESS = 2

-- Whether `index`, such as the attribute of a model, is the number of a plot of the row.
function WorldLayout.isPlot(index: unknown): boolean
	return type(index) == "number" and index % 1 == 0 and index >= 1 and index <= Config.PlotCount
end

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
		runner = spot(RUNNER_DEPTH),
		cart = { x = x - Config.PlotWidth * CART_LEFT, z = Config.PlotDepth * CART_DEPTH },
		cartSize = sized(CART_SHARE),
		-- The sign hangs over the mouth of the plot, in the middle of its front edge.
		sign = { x = x, z = 0 },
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

-- Returns the biomes of `biomes` (Config/Biomes by default) in the order of BiomeOrder.
function WorldLayout.biomes(biomes: BiomeTable?): { string }
	local all = biomes or Biomes
	local order = {}
	for _, name in Config.BiomeOrder do
		if all[name] then
			table.insert(order, name)
		end
	end
	return order
end

-- The strip of `name` in the world `all`, or nil when that world does not have it.
local function stripOf(name: string, all: BiomeTable): Biome?
	local start = Config.PlazaDepth
	for _, other in WorldLayout.biomes(all) do
		local length = all[other].Length
		if other == name then
			return { start = start, length = length, width = Config.StageWidth }
		end
		start += length
	end
	return nil
end

-- Returns the strip of biome `name`: it starts where the plaza ends plus the lengths of the
-- biomes before it. `biomes` is Config/Biomes by default. Throws for a biome the world lacks.
function WorldLayout.biome(name: string, biomes: BiomeTable?): Biome
	local strip = stripOf(name, biomes or Biomes)
	if strip == nil then
		error(`biome "{name}" does not exist in this world`, 2)
	end
	return strip
end

-- Returns the biome whose strip holds `z`, from its near edge up to its far one, or nil on the
-- plaza, on the plots or beyond the last biome.
function WorldLayout.biomeAt(z: number, biomes: BiomeTable?): string?
	local all = biomes or Biomes
	local along, start = -z, Config.PlazaDepth
	for _, name in WorldLayout.biomes(all) do
		local length = all[name].Length
		if along >= start and along < start + length then
			return name
		end
		start += length
	end
	return nil
end

-- Returns the gate of biome `name`: a wall from side to side of the strip, GATE_THICKNESS deep,
-- whose near face is the near edge of the biome. Throws for the first biome, which has none, and
-- for a biome the world lacks.
function WorldLayout.gate(name: string, biomes: BiomeTable?): Zone
	if WorldLayout.biomes(biomes)[1] == name then
		error(`biome "{name}" is the first one and has no gate`, 2)
	end
	local strip = stripOf(name, biomes or Biomes)
	if strip == nil then
		error(`biome "{name}" does not exist in this world`, 2)
	end
	return {
		center = { x = 0, z = -(strip.start + GATE_THICKNESS / 2) },
		size = { x = strip.width, z = GATE_THICKNESS },
	}
end

-- The rectangle between two corners, given in any order.
local function between(ax: number, az: number, bx: number, bz: number): Zone
	return {
		center = { x = (ax + bx) / 2, z = (az + bz) / 2 },
		size = { x = math.abs(ax - bx), z = math.abs(az - bz) },
	}
end

-- The far end of the last biome.
local function farEnd(biomes: BiomeTable?): number
	local order = WorldLayout.biomes(biomes)
	local last = WorldLayout.biome(order[#order], biomes)
	return -(last.start + last.length)
end

-- Returns the wide part of the map: the row of plots and the plaza.
function WorldLayout.base(): Zone
	local half = WorldLayout.rowWidth() / 2
	return between(-half, Config.PlotDepth, half, -Config.PlazaDepth)
end

-- Returns the narrow part of the map: the strips of every biome, as one rectangle.
function WorldLayout.stages(biomes: BiomeTable?): Zone
	local half = Config.StageWidth / 2
	return between(-half, -Config.PlazaDepth, half, farEnd(biomes))
end

-- Returns the ground beside the strips, one zone on each side, as wide as the plaza reaches past
-- them: inside `bounds` but out of the map.
function WorldLayout.outside(biomes: BiomeTable?): { Zone }
	local near, wide = Config.StageWidth / 2 + PAST_EDGE, WorldLayout.rowWidth() / 2
	local top, far = -Config.PlazaDepth - PAST_EDGE, farEnd(biomes)
	return { between(-wide, top, -near, far), between(near, top, wide, far) }
end

-- Whether a player may walk on `point`: on the row, the plaza or a strip, edges included.
function WorldLayout.isInside(point: Point, biomes: BiomeTable?): boolean
	local base, stages = WorldLayout.base(), WorldLayout.stages(biomes)
	return WorldLayout.inRectangle(point, base.center, base.size)
		or WorldLayout.inRectangle(point, stages.center, stages.size)
end

-- Returns the walls that close the map, `thickness` studs deep and just outside its edge: behind the
-- row, at both sides of the plaza, across its two shoulders, at both sides of the strips and past
-- the last one. They overlap at the corners, so nothing slips between two.
function WorldLayout.walls(thickness: number, biomes: BiomeTable?): { Zone }
	local wide, narrow = WorldLayout.rowWidth() / 2, Config.StageWidth / 2
	local back, step, far = Config.PlotDepth, -Config.PlazaDepth, farEnd(biomes)
	local walls = {
		between(-wide - thickness, back, wide + thickness, back + thickness),
		between(-narrow - thickness, far, narrow + thickness, far - thickness),
	}
	for _, side in { -1, 1 } do
		table.insert(walls, between(side * wide, back, side * (wide + thickness), step))
		table.insert(
			walls,
			between(side * narrow, step, side * (wide + thickness), step - thickness)
		)
		table.insert(walls, between(side * narrow, step, side * (narrow + thickness), far))
	end
	return walls
end

-- Returns the rectangle that holds the whole map: from the back of the row (z = PlotDepth) to the
-- far end of the last biome, as wide as the row. Part of it is `outside`.
function WorldLayout.bounds(biomes: BiomeTable?): Zone
	local half = WorldLayout.rowWidth() / 2
	return between(-half, Config.PlotDepth, half, farEnd(biomes))
end

-- Whether `point` is inside the rectangle of `size` around `center`, edges included.
function WorldLayout.inRectangle(point: Point, center: Point, size: Point): boolean
	return math.abs(point.x - center.x) <= size.x / 2 and math.abs(point.z - center.z) <= size.z / 2
end

return WorldLayout
