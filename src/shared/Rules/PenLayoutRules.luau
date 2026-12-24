--!strict
-- PenLayoutRules: where each beast of a pen has its place, so that none is ever inside another, however
-- many there are (spec 005, C08). The small ones have theirs on a ring round the pen, which they walk one
-- behind another; the big ones sleep in rows in the middle. When the pen is so full that they do not fit
-- at their size, all of them are drawn smaller, by the same share.
local PenWalk = require(script.Parent.Parent.Config.PenWalk)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point

-- The room a beast takes, standing or asleep, at the size it is drawn in the wild: how wide and long,
-- and how far behind its pivot the middle of that is.
export type Body = { read slot: number, read wide: number, read long: number, read back: number }

-- The ring: a rectangle of `halfX` by `halfZ` round `center`, with round corners, that the beasts have on
-- their inner side; their middles go `out` from it. `length` is its way round.
export type Ring = {
	read center: Point,
	read halfX: number,
	read halfZ: number,
	read corner: number,
	read out: number,
	read length: number,
}

-- The place of a beast. On the ring, `studs` is how far round it and `free` how much it may go on
-- without getting to the one ahead; in a row, both are nil and it is at `spot`, facing `heading`.
export type Seat = {
	read studs: number?,
	read free: number,
	read spot: Point,
	read heading: number,
	read back: number,
}

export type Layout = { read ring: Ring, read scale: number, read seats: { [number]: Seat } }

-- A row in the middle of the pen: its beasts, how wide they are together and how long the first is.
type Row = { bodies: { Body }, wide: number, long: number }

local GAP = PenWalk.Gap
-- The scales that are tried: from the whole size down.
local SCALE_STEP, LEAST_SCALE = 0.02, 0.1

-- How far from the sides of the ring the rows stay, as a share of the round of its corners: there a
-- beast cuts the corner by less than that.
local CUT = 1 - 1 / math.sqrt(2)

local PenLayoutRules = {}

-- The ring of `plot` for beasts that take a `lane` that wide and are up to `long`. A long one swings out
-- as it turns a corner: the ring keeps away from the edge of the pen what that takes.
local function ringOf(plot: WorldLayout.Plot, lane: number, long: number): Ring
	local turn = PenWalk.Corner + lane
	local swing = math.max(math.sqrt(turn ^ 2 + (long / 2) ^ 2) - turn - PenWalk.Over, 0)
	local halfX = plot.penSize.x / 2 - lane - swing
	local halfZ = plot.penSize.z / 2 - lane - swing
	local corner = math.max(math.min(PenWalk.Corner, halfX, halfZ), 0)
	return {
		center = plot.pen,
		halfX = halfX,
		halfZ = halfZ,
		corner = corner,
		out = lane / 2,
		length = 4 * (halfX + halfZ - 2 * corner) + 2 * math.pi * corner,
	}
end

-- The heading that faces along (x, z): the front of a beast is that of CFrame.Angles(0, heading, 0).
local function headingOf(x: number, z: number): number
	return math.atan2(-x, -z)
end

-- Where the middle of a beast `studs` round `ring` is, and which way it faces. It starts at the
-- side at +x and goes towards the bigger z.
function PenLayoutRules.onRing(ring: Ring, studs: number): (number, number, number)
	local corner, left = ring.corner, studs % ring.length
	local bend = corner * math.pi / 2
	-- Each side in turn, from the end of its corner: outwards is (nx, nz), and on is (-nz, nx).
	local nx, nz = 1, 0
	for _ = 1, 5 do
		local half = if nz == 0 then ring.halfZ else ring.halfX
		local reach = if nz == 0 then ring.halfX else ring.halfZ
		local straight = 2 * (half - corner)
		if left <= straight then
			local along, away = left - straight / 2, reach + ring.out
			return ring.center.x + nx * away - nz * along,
				ring.center.z + nz * away + nx * along,
				headingOf(-nz, nx)
		end
		left -= straight
		if left <= bend and corner > 0 then
			local turn = left / corner
			local x = nx * math.cos(turn) - nz * math.sin(turn)
			local z = nz * math.cos(turn) + nx * math.sin(turn)
			-- The middle of the round of this corner.
			local cx = nx * (reach - corner) - nz * (half - corner)
			local cz = nz * (reach - corner) + nx * (half - corner)
			local away = corner + ring.out
			return ring.center.x + cx + x * away, ring.center.z + cz + z * away, headingOf(-z, x)
		end
		left -= bend
		nx, nz = -nz, nx
	end
	return PenLayoutRules.onRing(ring, 0)
end

-- The rows of `bodies`, the longest first, at `scale` in the room inside `ring`, or nil when they do not
-- fit in it.
local function rowsOf(bodies: { Body }, scale: number, ring: Ring): { Row }?
	local cut = CUT * ring.corner
	local wide, deep = 2 * (ring.halfX - cut), 2 * (ring.halfZ - cut)
	local rows: { Row } = {}
	for _, body in bodies do
		local row, takes = rows[#rows], body.wide * scale + GAP
		if row == nil or row.wide + takes > wide then
			row = { bodies = {}, wide = 0, long = body.long * scale + GAP }
			table.insert(rows, row)
			deep -= row.long
		end
		row.wide += takes
		table.insert(row.bodies, body)
		if deep < 0 or row.wide > wide then
			return nil
		end
	end
	return rows
end

-- Gives the beasts of `rows` their places inside `ring`, with the room that is left spread between them.
-- Some face the plaza and some the back.
local function seatRows(rows: { Row }, scale: number, ring: Ring, seats: { [number]: Seat })
	local taken = 0
	for _, row in rows do
		taken += row.long
	end
	local halfX, halfZ = ring.halfX - CUT * ring.corner, ring.halfZ - CUT * ring.corner
	local between = (2 * halfZ - taken) / (#rows + 1)
	local z = ring.center.z - halfZ + between
	for _, row in rows do
		local space = (2 * halfX - row.wide) / (#row.bodies + 1)
		local x = ring.center.x - halfX + space
		for _, body in row.bodies do
			local takes = body.wide * scale + GAP
			seats[body.slot] = {
				studs = nil,
				free = 0,
				spot = { x = x + takes / 2, z = z + row.long / 2 },
				heading = if body.slot % 3 == 0 then math.pi else 0,
				back = body.back * scale,
			}
			x += takes + space
		end
		z += row.long + between
	end
end

-- Gives `bodies` their places round `ring`, one behind another, with the room that is left spread.
local function seatRing(bodies: { Body }, scale: number, ring: Ring, seats: { [number]: Seat })
	local left = ring.length
	for _, body in bodies do
		left -= body.long * scale + GAP
	end
	local free = left / math.max(#bodies, 1)
	local studs = 0
	for _, body in bodies do
		local takes = body.long * scale + GAP
		local x, z, heading = PenLayoutRules.onRing(ring, studs + takes / 2)
		seats[body.slot] = {
			studs = studs + takes / 2,
			free = free,
			spot = { x = x, z = z },
			heading = heading,
			back = body.back * scale,
		}
		studs += takes + free
	end
end

-- The layout of `bodies`, the longest first, at `scale` with the last `count` of them on the ring, or
-- nil when they do not fit so.
local function layoutWith(
	plot: WorldLayout.Plot,
	bodies: { Body },
	scale: number,
	count: number
): Layout?
	local first = #bodies - count + 1
	local lane, needs = 0, 0
	for at = first, #bodies do
		lane = math.max(lane, bodies[at].wide * scale + GAP)
		needs += bodies[at].long * scale + GAP
	end
	local ring = ringOf(plot, lane, if count > 0 then bodies[first].long * scale else 0)
	if ring.halfX <= 0 or ring.halfZ <= 0 or needs > ring.length then
		return nil
	end
	local rows = rowsOf(table.move(bodies, 1, first - 1, 1, {}), scale, ring)
	if rows == nil then
		return nil
	end
	local seats: { [number]: Seat } = {}
	seatRows(rows, scale, ring, seats)
	seatRing(table.move(bodies, first, #bodies, 1, {}), scale, ring, seats)
	return { ring = ring, scale = scale, seats = seats }
end

-- Returns the place of every one of `bodies` in the pen of plot `index`, by their slots: as big as they
-- fit with the share `Strollers` of them on the ring or more and, at that size, with as many there as there
-- is room for. The same bodies give the same
-- places, in any order.
function PenLayoutRules.layout(index: number, bodies: { Body }): Layout
	local plot, sorted = WorldLayout.plot(index), table.clone(bodies)
	table.sort(sorted, function(a: Body, b: Body): boolean
		return if a.long ~= b.long then a.long > b.long else a.slot < b.slot
	end)
	for scale = 1, LEAST_SCALE, -SCALE_STEP do
		for count = #sorted, math.ceil(#sorted * PenWalk.Strollers), -1 do
			local layout = layoutWith(plot, sorted, scale, count)
			if layout then
				return layout
			end
		end
	end
	error(`no room for {#bodies} beasts in the pen of plot {index}`, 2)
end

return PenLayoutRules
