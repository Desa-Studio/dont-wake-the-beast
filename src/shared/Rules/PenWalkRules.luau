--!strict
-- PenWalkRules: where each beast of a pen is as it strolls about it, as a function of time (decision
-- D99). It goes from spot to spot in legs: it turns, walks to the next spot and rests there until the
-- leg is over. Every client works out the same leg from the plot, the slot of the beast and the clock
-- they share, so nobody sends anything.
--
-- The spots are a grid with more of them than beasts. All the beasts of a plot go round one tour of
-- it, each one spot ahead of the next slot's and leaving just after the beast that rests where it is
-- going: so no two rest on each other. The tour jumps about the grid, so nobody sees it.
local Economy = require(script.Parent.Parent.Config.Economy)
local PenWalk = require(script.Parent.Parent.Config.PenWalk)
local World = require(script.Parent.Parent.Config.World)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point

-- One leg of a stroll: `facing` is the heading of the beast as it starts, that of the leg before, and
-- `walkSeconds` how long it takes to arrive, turn included. Times are the server's.
export type Leg = {
	read from: Point,
	read to: Point,
	read facing: number,
	read startsAt: number,
	read walkSeconds: number,
}

-- Where a beast is and which way it faces: its front is that of CFrame.Angles(0, heading, 0).
-- `moving` while it turns or walks.
export type Walk = { read x: number, read z: number, read heading: number, read moving: boolean }

local PenWalkRules = {}

local SPOTS = PenWalk.Columns * PenWalk.Rows
assert(SPOTS > Economy.PenMax, "PenWalkRules: a full pen needs more spots than beasts")
local SPEED, LEG = PenWalk.WalkStuds, PenWalk.LegSeconds
-- How fast a beast turns, in radians per second, and how far it goes while it turns the last right
-- angle: its speed is the share of WalkStuds that points where it is going.
local TURN = math.pi / PenWalk.TurnSeconds
local TURN_STUDS = SPEED / TURN

-- How far a beast may go from the middle of the pen of `plot`, along each axis.
local function roomOf(plot: WorldLayout.Plot): Point
	return {
		x = plot.penSize.x / 2 - PenWalk.Margin,
		z = plot.penSize.z / 2 - PenWalk.Margin,
	}
end

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Where in `left` the spot to go to from `here` is: the first one neither too near nor too far, or
-- the nearest when there is none.
local function nextOf(here: Point, left: { Point }): number
	local best = 1
	for at, spot in left do
		local studs = distance(here, spot)
		if studs >= PenWalk.NextMin and studs <= PenWalk.NextMax then
			return at
		elseif studs < distance(here, left[best]) then
			best = at
		end
	end
	return best
end

-- The spots of the pen of plot `index` in the order its beasts go round them.
local function tourOf(index: number): { Point }
	local plot = WorldLayout.plot(index)
	local room = roomOf(plot)
	local left: { Point } = {}
	for row = 0, PenWalk.Rows - 1 do
		for column = 0, PenWalk.Columns - 1 do
			table.insert(left, {
				x = plot.pen.x + room.x * (2 * column / (PenWalk.Columns - 1) - 1),
				z = plot.pen.z + room.z * (2 * row / (PenWalk.Rows - 1) - 1),
			})
		end
	end
	Random.new(index):Shuffle(left)
	local tour = { table.remove(left) :: Point }
	while #left > 0 do
		table.insert(tour, table.remove(left, nextOf(tour[#tour], left)) :: Point)
	end
	return tour
end

local TOURS: { { Point } } = {}
for index = 1, World.PlotCount do
	TOURS[index] = tourOf(index)
end
table.freeze(TOURS)

-- Where the beast of `slot` rests at the end of its leg number `count`: a little off its spot, and
-- never nearer the fence than it may go. The beast of the slot before rests at the very same place a
-- leg later: so one that moves up a slot when another is sold is already where its next leg ends.
local function restOf(index: number, slot: number, count: number): Point
	local plot = WorldLayout.plot(index)
	local along = slot + count
	local room, spot = roomOf(plot), TOURS[index][along % SPOTS + 1]
	local random = Random.new(along * World.PlotCount + index)
	local function near(middle: number, reach: number, at: number): number
		local off = random:NextNumber(-PenWalk.Jitter, PenWalk.Jitter)
		return math.clamp(at + off, middle - reach, middle + reach)
	end
	local x = near(plot.pen.x, room.x, spot.x)
	return { x = x, z = near(plot.pen.z, room.z, spot.z) }
end

-- The heading that faces `to` from `from`.
local function course(from: Point, to: Point): number
	return math.atan2(from.x - to.x, from.z - to.z)
end

-- The turn from heading `from` to heading `to`, the short way round, in radians.
local function turnBetween(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

-- How far a beast goes while it turns from `off` radians away from where it is going until it faces
-- it: nothing until it is within a right angle.
local function studsTurning(off: number): number
	return TURN_STUDS * math.sin(math.min(off, math.pi / 2))
end

-- The leg in course at `now` of the beast on spot `slot` of the pen of plot `plot`: the same on every
-- client. The legs of a pen start one beast after another, the last slot first.
function PenWalkRules.leg(plot: number, slot: number, now: number): Leg
	local phase = 1 - slot / SPOTS
	local count = math.floor(now / LEG - phase)
	local before, from, to =
		restOf(plot, slot, count - 2), restOf(plot, slot, count - 1), restOf(plot, slot, count)
	local facing = course(before, from)
	local off = math.abs(turnBetween(facing, course(from, to)))
	local straight = math.max(0, distance(from, to) - studsTurning(off))
	return {
		from = from,
		to = to,
		facing = facing,
		startsAt = (count + phase) * LEG,
		walkSeconds = off / TURN + straight / SPEED,
	}
end

-- Where a beast that was at `from` is `seconds` later, on its way to the end of `leg`: it turns
-- towards it and walks as far as it faces it, from wherever it is, and stays once it is there.
function PenWalkRules.advance(from: Walk, leg: Leg, seconds: number): Walk
	local to = leg.to
	local left = distance(from, to)
	if left < 1e-6 then
		return { x = to.x, z = to.z, heading = from.heading, moving = false }
	end
	local turn = turnBetween(from.heading, course(from, to))
	local off = math.abs(turn)
	local turned = math.min(off, TURN * seconds)
	local heading = from.heading + math.sign(turn) * turned
	local went = studsTurning(off)
		- studsTurning(off - turned)
		+ SPEED * math.max(0, seconds - turned / TURN)
	if went >= left then
		return { x = to.x, z = to.z, heading = heading, moving = false }
	end
	local share = went / left
	return {
		x = from.x + (to.x - from.x) * share,
		z = from.z + (to.z - from.z) * share,
		heading = heading,
		moving = true,
	}
end

-- The spot of the pen of plot `index` for a beast that will stand still there facing the plaza, with
-- others standing at `taken`: the one with the most room, so that they spread over the whole pen
-- before any two stand one behind the other.
function PenWalkRules.clearSpot(index: number, taken: { Point }): Point
	local spots = WorldLayout.penSpots(index)
	local best, most = spots[1], -1
	for _, spot in spots do
		local room = math.huge
		for _, other in taken do
			local beside, behind = math.abs(spot.x - other.x), math.abs(spot.z - other.z)
			room = math.min(room, math.max(beside, behind / PenWalk.LongTimes))
		end
		if room > most then
			best, most = spot, room
		end
	end
	return best
end

-- Where the beast of `leg` is at `now`, for a drawing that is born then.
function PenWalkRules.at(leg: Leg, now: number): Walk
	local start: Walk = { x = leg.from.x, z = leg.from.z, heading = leg.facing, moving = false }
	return PenWalkRules.advance(start, leg, math.max(0, now - leg.startsAt))
end

return PenWalkRules
