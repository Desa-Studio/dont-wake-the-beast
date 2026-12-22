--!strict
-- PatrolRules: where a wild beast is on its patrol, as a function of time (decision D80): it goes
-- from one end of a straight stretch across the strip to the other and back, over and over. The
-- server and every client work out the same place from the clock they share.
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point

local PatrolRules = {}

-- The share of the way there and back a patrol has done at `now`, from 0 up to 1.
local function shareAt(seconds: number, phase: number, now: number): number
	return (now / seconds + phase) % 1
end

-- Returns where a wild beast is at `now`: from center.x - length/2 to center.x + length/2 and back
-- in `seconds`, `phase` (a share of that, from 0 to 1) ahead of the clock.
function PatrolRules.positionAt(
	center: Point,
	length: number,
	seconds: number,
	phase: number,
	now: number
): Point
	local share = shareAt(seconds, phase, now)
	local there = if share < 0.5 then 2 * share else 2 - 2 * share
	return { x = center.x + (there - 0.5) * length, z = center.z }
end

-- Returns which way along x it goes at `now`: 1 on the way there, -1 on the way back.
function PatrolRules.directionAt(seconds: number, phase: number, now: number): number
	return if shareAt(seconds, phase, now) < 0.5 then 1 else -1
end

-- Whether a wild beast at `beast` reaches a player at `player`: within `reach` studs, edge
-- included.
function PatrolRules.inReach(beast: Point, player: Point, reach: number): boolean
	return (beast.x - player.x) ^ 2 + (beast.z - player.z) ^ 2 <= reach ^ 2
end

return PatrolRules
