--!strict
-- LooseRules: how long a loose beast lasts and how one that got away awake runs across the map.
local Trip = require(script.Parent.Parent.Config.Trip)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

-- How far a diagonal of length 1 goes along each of its two sides.
local DIAGONAL = math.sqrt(0.5)

local LooseRules = {}

-- Returns when a beast that got loose at `escapedAt` disappears: LooseSeconds later.
function LooseRules.expiresAt(escapedAt: number): number
	return escapedAt + Trip.LooseSeconds
end

-- Returns a random direction on the ground, of length 1, from the caller's generator: within
-- LooseSpreadDegrees of `away` when it is given, and any at all without it.
function LooseRules.heading(rng: Random, away: Point?): Point
	local spread = if away then math.rad(Trip.LooseSpreadDegrees) else math.pi
	local ahead = if away then math.atan2(away.z, away.x) else 0
	local angle = ahead + rng:NextNumber(-spread, spread)
	return { x = math.cos(angle), z = math.sin(angle) }
end

-- Returns where a beast that gets away from someone at `from` who faces `facing`, of length 1,
-- lands, inside `bounds`, and which way it runs off: LooseDropStuds away, diagonally ahead of them
-- on their right (`side` 1) or their left (-1), so that they do not walk into it.
function LooseRules.escape(from: Point, facing: Point, side: number, bounds: Zone): (Point, Point)
	local away = {
		x = (facing.x - side * facing.z) * DIAGONAL,
		z = (facing.z + side * facing.x) * DIAGONAL,
	}
	local halfX, halfZ = bounds.size.x / 2, bounds.size.z / 2
	local x = from.x + away.x * Trip.LooseDropStuds
	local z = from.z + away.z * Trip.LooseDropStuds
	local landing = {
		x = math.clamp(x, bounds.center.x - halfX, bounds.center.x + halfX),
		z = math.clamp(z, bounds.center.z - halfZ, bounds.center.z + halfZ),
	}
	return landing, away
end

-- Folds `value` back into `low`..`high` as if it bounced off each end, and says whether it ends up
-- going the other way: an odd number of bounces turns it around.
local function fold(value: number, low: number, high: number): (number, boolean)
	local width = high - low
	if width <= 0 then
		return low, false
	end
	local bounces = math.floor((value - low) / width)
	local into = (value - low) - bounces * width
	if bounces % 2 == 0 then
		return low + into, false
	end
	return high - into, true
end

-- Returns where a beast that runs from `from` along `heading` for `seconds`, at LooseRunSpeed, is
-- and where it heads then. It bounces off the edges of `bounds`, so it never leaves them.
function LooseRules.run(from: Point, heading: Point, seconds: number, bounds: Zone): (Point, Point)
	local reach = Trip.LooseRunSpeed * seconds
	local halfX, halfZ = bounds.size.x / 2, bounds.size.z / 2
	local x, turnX =
		fold(from.x + heading.x * reach, bounds.center.x - halfX, bounds.center.x + halfX)
	local z, turnZ =
		fold(from.z + heading.z * reach, bounds.center.z - halfZ, bounds.center.z + halfZ)
	local nextHeading = {
		x = if turnX then -heading.x else heading.x,
		z = if turnZ then -heading.z else heading.z,
	}
	return { x = x, z = z }, nextHeading
end

return LooseRules
