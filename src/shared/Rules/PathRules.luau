--!strict
-- PathRules: the way on the ground from one point to another that goes round what is solid, for the
-- arrows a new player follows to the letter (spec 005, C06). It is the shortest one that keeps `room`
-- studs from every solid: it starts straight, looks at what that goes through, and turns only at the
-- corners of those, over and over until it goes through nothing. So a map of hundreds of solids costs
-- what the few in the way do.
local Landmarks = require(script.Parent.Parent.Config.Landmarks)
local MapPieces = require(script.Parent.Parent.Config.MapPieces)
local World = require(script.Parent.Parent.Config.World)
local LandmarkRules = require(script.Parent.LandmarkRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

-- The ground a way does not go through because of `zone`, by its edges, and the corners it turns at.
export type Block = {
	read zone: Zone,
	-- How far from the zone its corners are.
	read room: number,
	read left: number,
	read right: number,
	read near: number,
	read far: number,
	read corners: { Corner },
}

-- A corner of a block, and to which side of the block it is along each axis: 1 or -1.
type Corner = { read point: Point, read x: number, read z: number }

-- One place of the search: the corner it is, if any, how long the way to it is and the place before it.
type Place = {
	read point: Point,
	read corner: Corner?,
	length: number,
	before: Place?,
	done: boolean,
}

-- What an edge gives way, in studs, so that a way that runs along one does not go through it.
local TOUCH = 0.01
-- How thick the walls of the map are here: nothing gets a corner on the other side.
local WALL_THICKNESS = 20

local PathRules = {}

-- Returns the ground of all that never moves and stops a character: what is solid of the pieces of the
-- map, fences included, the treadmill of every plot and the spot where its cart parks, even with none on
-- it, and the walls of the map.
function PathRules.fixed(): { Zone }
	local zones = LandmarkRules.solids(nil, Landmarks, MapPieces)
	for index = 1, World.PlotCount do
		local plot = WorldLayout.plot(index)
		table.insert(zones, { center = plot.treadmill, size = plot.treadmillSize })
		table.insert(zones, { center = plot.cart, size = plot.cartSize })
	end
	local walls = WorldLayout.walls(WALL_THICKNESS)
	return table.move(walls, 1, #walls, #zones + 1, zones)
end

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- How far `point` is out of `zone` along the axis that keeps it farthest; less than 0 inside.
local function clearance(point: Point, zone: Zone): number
	return math.max(
		math.abs(point.x - zone.center.x) - zone.size.x / 2,
		math.abs(point.z - zone.center.z) - zone.size.z / 2
	)
end

-- What `zone` blocks to a way that keeps `least` studs from it and turns `room` studs from its corners.
local function blockOf(zone: Zone, least: number, room: number): Block
	local x, z = zone.center.x, zone.center.z
	local halfX, halfZ = zone.size.x / 2, zone.size.z / 2
	local wide, deep = halfX + room, halfZ + room
	return {
		zone = zone,
		room = room,
		left = x - halfX - least + TOUCH,
		right = x + halfX + least - TOUCH,
		near = z - halfZ - least + TOUCH,
		far = z + halfZ + least - TOUCH,
		corners = {
			{ point = { x = x - wide, z = z - deep }, x = -1, z = -1 },
			{ point = { x = x + wide, z = z - deep }, x = 1, z = -1 },
			{ point = { x = x - wide, z = z + deep }, x = -1, z = 1 },
			{ point = { x = x + wide, z = z + deep }, x = 1, z = 1 },
		},
	}
end

-- Returns what `solids` block to a way that keeps `room` studs from them. The caller keeps it: it is
-- most of the work, and the same for every way.
function PathRules.blocks(solids: { Zone }, room: number): { Block }
	local blocks: { Block } = {}
	for _, zone in solids do
		table.insert(blocks, blockOf(zone, room, room))
	end
	return blocks
end

local function holds(block: Block, point: Point): boolean
	return point.x > block.left
		and point.x < block.right
		and point.z > block.near
		and point.z < block.far
end

-- Those of `blocks` that count between `from` and `to`. One with an end in its zone does not, as the
-- treadmill the player goes to; an end that is only nearer to it than the rest of the way has to be gets
-- by with the room it has, and leaves for corners with all of it.
local function between(blocks: { Block }, from: Point, to: Point): { Block }
	local counted: { Block } = {}
	for _, block in blocks do
		if not holds(block, from) and not holds(block, to) then
			table.insert(counted, block)
			continue
		end
		local zone = block.zone
		local least = math.min(clearance(from, zone), clearance(to, zone))
		if least >= 0 then
			table.insert(counted, blockOf(zone, least, block.room))
		end
	end
	return counted
end

-- Whether the straight step `from → to` goes through `block`.
local function cuts(from: Point, to: Point, block: Block): boolean
	local first, last = 0, 1
	local dx, dz = to.x - from.x, to.z - from.z
	if dx ~= 0 then
		local a, b = (block.left - from.x) / dx, (block.right - from.x) / dx
		first = math.max(first, math.min(a, b))
		last = math.min(last, math.max(a, b))
	elseif from.x <= block.left or from.x >= block.right then
		return false
	end
	if dz ~= 0 then
		local a, b = (block.near - from.z) / dz, (block.far - from.z) / dz
		first = math.max(first, math.min(a, b))
		last = math.min(last, math.max(a, b))
	elseif from.z <= block.near or from.z >= block.far then
		return false
	end
	return first < last
end

local function isOpen(from: Point, to: Point, blocks: { Block }): boolean
	for _, block in blocks do
		if cuts(from, to, block) then
			return false
		end
	end
	return true
end

local function placeAt(point: Point, corner: Corner?): Place
	return { point = point, corner = corner, length = math.huge, before = nil, done = false }
end

-- The places a way may turn at: the corners of `chosen`, and `to`, last.
local function placesOf(to: Point, chosen: { Block }): { Place }
	local places: { Place } = {}
	for _, block in chosen do
		for _, corner in block.corners do
			table.insert(places, placeAt(corner.point, corner))
		end
	end
	table.insert(places, placeAt(to, nil))
	return places
end

-- Whether the step `from → to` brushes past the block of `corner`, one of its ends, as every step of a
-- shortest way does: neither into the block nor straight away from it.
local function brushes(from: Point, to: Point, corner: Corner?): boolean
	return corner == nil or (to.x - from.x) * corner.x * (to.z - from.z) * corner.z <= 0
end

-- Reaches from `place` the places it has a shorter way to, through none of `chosen`.
local function reach(place: Place, places: { Place }, chosen: { Block })
	local from = place.point
	for _, other in places do
		local to = other.point
		local length = place.length + distance(from, to)
		if
			not other.done
			and length < other.length
			-- An end may be nearer to a block than its corners are: from the start and to the target any
			-- step will do.
			and (other.corner == nil or brushes(from, to, place.corner))
			and (place.corner == nil or brushes(from, to, other.corner))
			and isOpen(from, to, chosen)
		then
			other.length, other.before = length, place
		end
	end
end

-- The place of `places` that is not done with the least way through it to `to`, or nil for none.
local function nextOf(places: { Place }, to: Point): Place?
	local found: Place?, least = nil, math.huge
	for _, place in places do
		if not place.done and place.length < math.huge then
			local length = place.length + distance(place.point, to)
			if length < least then
				found, least = place, length
			end
		end
	end
	return found
end

-- The points of the way that ends in `last`, from its start on.
local function wayTo(last: Place): { Point }
	local way: { Point } = {}
	local place: Place? = last
	while place do
		table.insert(way, 1, place.point)
		place = place.before
	end
	return way
end

-- The shortest way from `from` to `to` that goes through none of `chosen`, or nil without one.
local function shortest(from: Point, to: Point, chosen: { Block }): { Point }?
	local places = placesOf(to, chosen)
	local goal = places[#places]
	local place: Place? = placeAt(from, nil)
	if place then
		place.length = 0
	end
	while place and place ~= goal do
		place.done = true
		reach(place, places, chosen)
		place = nextOf(places, to)
	end
	return if place then wayTo(place) else nil
end

-- Moves from `blocks` to `chosen` those that `way` goes through. Returns whether there was any.
local function choose(way: { Point }, blocks: { Block }, chosen: { Block }): boolean
	local before = #chosen
	for _, block in blocks do
		for index = 2, #way do
			if cuts(way[index - 1], way[index], block) and not table.find(chosen, block) then
				table.insert(chosen, block)
			end
		end
	end
	return #chosen > before
end

-- Returns how long `way` is.
function PathRules.lengthOf(way: { Point }): number
	local length = 0
	for index = 2, #way do
		length += distance(way[index - 1], way[index])
	end
	return length
end

-- Returns whether `way` still goes through none of `blocks`.
function PathRules.isOpen(way: { Point }, blocks: { Block }): boolean
	return not choose(way, between(blocks, way[1], way[#way]), {})
end

-- Returns the points of the shortest way from `from` to `to`, both included, through none of `blocks`.
-- Without any way, the straight one.
function PathRules.around(from: Point, to: Point, blocks: { Block }): { Point }
	local counted = between(blocks, from, to)
	local chosen: { Block } = {}
	local way: { Point } = { from, to }
	while choose(way, counted, chosen) do
		local found = shortest(from, to, chosen)
		if found == nil then
			return { from, to }
		end
		way = found
	end
	return way
end

-- Returns what is left of `way` for who is `here`, on it or close by, without looking for another:
-- past every turn they already see beyond. nil once something is between them and it.
function PathRules.follow(way: { Point }, here: Point, blocks: { Block }): { Point }?
	local counted = between(blocks, here, way[#way])
	for index = #way, 2, -1 do
		if isOpen(here, way[index], counted) then
			return table.move(way, index, #way, 2, { here })
		end
	end
	return nil
end

return PathRules
