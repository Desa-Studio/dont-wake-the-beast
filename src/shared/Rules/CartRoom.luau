--!strict
-- CartRoom: on which side of its owner a cart appears: behind, or on the nearest side where it
-- stands clear of everything solid with nothing between the two. On the ground plane, in numbers
-- only: what stands there is a list of rectangles along the axes, as all the map builds.
local Carts = require(script.Parent.Parent.Config.Carts)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

-- A rectangle turned any way: half its length lies along `along` and half its width across it.
type Turned = { read center: Point, read along: Point, read half: Point }

-- The room left around a cart, in studs.
local MARGIN = 0.25
-- The sides that are tried, in degrees from behind and in this order; positive is to the right.
local TURNS = table.freeze({ 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 })

local CartRoom = {}

local function dot(a: Point, b: Point): number
	return a.x * b.x + a.z * b.z
end

-- The point `distance` from `from` towards the unit vector `direction`.
local function away(from: Point, direction: Point, distance: number): Point
	return { x = from.x + direction.x * distance, z = from.z + direction.z * distance }
end

-- Whether `shape` and `solid` overlap: no axis of either keeps them apart.
local function overlaps(shape: Turned, solid: Zone): boolean
	local between = { x = solid.center.x - shape.center.x, z = solid.center.z - shape.center.z }
	local along = shape.along
	local across = { x = along.z, z = -along.x }
	for _, axis in { { x = 1, z = 0 }, { x = 0, z = 1 }, along, across } do
		local ofShape = shape.half.z * math.abs(dot(along, axis))
			+ shape.half.x * math.abs(dot(across, axis))
		local ofSolid = (solid.size.x * math.abs(axis.x) + solid.size.z * math.abs(axis.z)) / 2
		if math.abs(dot(between, axis)) >= ofShape + ofSolid then
			return false
		end
	end
	return true
end

-- Whether a cart of `size` hitched at `hitch` towards `side` stands clear of `solids`, with none of
-- them between the two. What the owner stands on is under the hitch, not in between.
local function isClear(hitch: Point, side: Point, size: Point, solids: { Zone }): boolean
	local length = Carts.HitchLength
	local body: Turned = {
		center = away(hitch, side, length + size.z / 2),
		along = side,
		half = { x = size.x / 2 + MARGIN, z = size.z / 2 + MARGIN },
	}
	local rod: Turned = {
		center = away(hitch, side, length / 2),
		along = side,
		half = { x = 0, z = length / 2 },
	}
	for _, solid in solids do
		if overlaps(body, solid) then
			return false
		end
		local isUnder = WorldLayout.inRectangle(hitch, solid.center, solid.size)
		if not isUnder and overlaps(rod, solid) then
			return false
		end
	end
	return true
end

-- Returns the unit vector from `hitch`, the point of the owner a cart hangs from, to the front of
-- the cart: `behind` if a cart of `size` (its width in x, its length in z) is clear of `solids`
-- there, the nearest side to it that is clear otherwise, and `behind` again when none is.
function CartRoom.side(hitch: Point, behind: Point, size: Point, solids: { Zone }): Point
	local right = { x = behind.z, z = -behind.x }
	for _, degrees in TURNS do
		local turn = math.rad(degrees)
		local side = away(
			{ x = behind.x * math.cos(turn), z = behind.z * math.cos(turn) },
			right,
			math.sin(turn)
		)
		if isClear(hitch, side, size, solids) then
			return side
		end
	end
	return behind
end

return CartRoom
