--!strict
-- PenWalkRules: where each beast of a pen is as time goes by (decision D99 and spec 005, C08). Those on
-- the ring of Rules/PenLayoutRules stroll together, by turns: they go on round it for a while, each at
-- its own pace but never as far as the one ahead, and then rest. Those in the rows stay on their places
-- and sleep, but for a while in which they are awake. Every client works it out from the layout, the slot
-- of the beast and the clock they share, so nobody sends anything.
local PenWalk = require(script.Parent.Parent.Config.PenWalk)
local PenLayoutRules = require(script.Parent.PenLayoutRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Seat = PenLayoutRules.Seat
type Layout = PenLayoutRules.Layout

-- Where a beast is and which way it faces: its front is that of CFrame.Angles(0, heading, 0).
-- `moving` while it walks and `asleep` while it sleeps.
export type Walk = {
	read x: number,
	read z: number,
	read heading: number,
	read moving: boolean,
	read asleep: boolean,
}

-- How far the ones on the ring go in a turn, but for what each one does more or less.
local TURN_STUDS = PenWalk.WalkStuds * PenWalk.StrollSeconds
local CYCLE = PenWalk.StrollSeconds + PenWalk.RestSeconds
-- Two shares that never fall into step with whole numbers, to spread the beasts and the turns.
local BY_SLOT, BY_TURN = 0.618034, 0.414214
-- The share of the way to another place in which a beast turns to where it goes, and back at its end.
local TURNING = 0.2

local PenWalkRules = {}

-- The turn from heading `from` to heading `to`, the short way round, in radians.
local function turnBetween(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

-- How far past its place on the ring the beast of `slot` is after turn `count`: less than what is free
-- up to the one ahead, wherever that one is.
local function ahead(seat: Seat, slot: number, count: number): number
	return math.min(seat.free, PenWalk.PaceStuds) * ((slot * BY_SLOT + count * BY_TURN) % 1)
end

-- Where the beast of `slot` is at `now`, with its place in `layout`.
function PenWalkRules.at(layout: Layout, slot: number, now: number): Walk
	local seat = layout.seats[slot]
	local x, z, heading = seat.spot.x, seat.spot.z, seat.heading
	local moving, asleep = false, false
	if seat.studs then
		local count = math.floor(now / CYCLE)
		-- All of a ring set off and stop at once: so none gets to the one ahead on the way either.
		local share = math.min((now - count * CYCLE) / PenWalk.StrollSeconds, 1)
		local from = count * TURN_STUDS + ahead(seat, slot, count)
		local to = (count + 1) * TURN_STUDS + ahead(seat, slot, count + 1)
		x, z, heading = PenLayoutRules.onRing(layout.ring, seat.studs + from + (to - from) * share)
		moving = share < 1
	else
		asleep = (now / PenWalk.WakeSeconds + slot * BY_SLOT) % 1 > PenWalk.AwakeShare
	end
	-- What has its place is the middle of the beast: its pivot is `back` ahead of it.
	return {
		x = x - seat.back * math.sin(heading),
		z = z - seat.back * math.cos(heading),
		heading = heading,
		moving = moving,
		asleep = asleep,
	}
end

-- Where a beast that was just delivered to plot `index` comes into its pen, facing the back.
function PenWalkRules.door(index: number): Walk
	local plot = WorldLayout.plot(index)
	local z = plot.pen.z - plot.penSize.z / 2
	return { x = plot.pen.x, z = z, heading = math.pi, moving = true, asleep = false }
end

-- Where a beast that was at `from` is after `share` of its way to `to`, its place in a new layout: it
-- turns to where it goes, walks there and turns as it has to be.
function PenWalkRules.between(from: Walk, to: Walk, share: number): Walk
	if share >= 1 then
		return to
	end
	local dx, dz = to.x - from.x, to.z - from.z
	local isFar = math.sqrt(dx * dx + dz * dz) > PenWalk.TurnStuds
	local course = if isFar then math.atan2(-dx, -dz) else to.heading
	local heading = if share < 1 - TURNING
		then from.heading + turnBetween(from.heading, course) * math.min(share / TURNING, 1)
		else course + turnBetween(course, to.heading) * (share - 1 + TURNING) / TURNING
	return {
		x = from.x + dx * share,
		z = from.z + dz * share,
		heading = heading,
		moving = true,
		asleep = false,
	}
end

return PenWalkRules
