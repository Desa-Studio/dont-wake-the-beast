--!strict
-- LooseRules: how long a loose beast lasts and how one that got away awake runs across the map.
local Trip = require(script.Parent.Parent.Config.Trip)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

local LooseRules = {}

-- Returns when a beast that got loose at `escapedAt` disappears: LooseSeconds later.
function LooseRules.expiresAt(escapedAt: number): number
	return escapedAt + Trip.LooseSeconds
end

-- Returns a random direction on the ground, of length 1, from the caller's generator.
function LooseRules.heading(rng: Random): Point
	local angle = rng:NextNumber(0, 2 * math.pi)
	return { x = math.cos(angle), z = math.sin(angle) }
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
