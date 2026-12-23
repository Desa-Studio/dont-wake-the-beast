--!strict
-- ZoneRules: which zones on the ground a step walks into. A step is a straight segment between
-- two positions, so a zone crossed between two frames, at any speed, still counts. Also how near a
-- step passes a point, and wider zones.
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

local ZoneRules = {}

-- On one axis, the range of t for which `start + t · delta` lies within `half` of `center`, edges
-- included. A step that does not move on the axis gets (-inf, inf) when it lies inside the slab
-- and (inf, inf), an empty range, when it lies outside.
local function span(start: number, delta: number, center: number, half: number): (number, number)
	if delta == 0 then
		return if math.abs(start - center) <= half then -math.huge else math.huge, math.huge
	end
	local a, b = (center - half - start) / delta, (center + half - start) / delta
	return math.min(a, b), math.max(a, b)
end

-- Whether the segment `from → to` touches `zone`, edges included.
local function touches(from: Point, to: Point, zone: Zone): boolean
	local lowX, highX = span(from.x, to.x - from.x, zone.center.x, zone.size.x / 2)
	local lowZ, highZ = span(from.z, to.z - from.z, zone.center.z, zone.size.z / 2)
	return math.max(0, lowX, lowZ) <= math.min(1, highX, highZ)
end

-- Returns, in order, the indices of the zones that the step `from → to` touches and that `from`
-- was not already inside; a zone's edge counts as inside. With `into`, the indices go there,
-- after emptying it, and `into` is returned: a loop that runs every frame allocates nothing.
function ZoneRules.entered(from: Point, to: Point, zones: { Zone }, into: { number }?): { number }
	local found = into or {}
	table.clear(found)
	for index, zone in zones do
		if
			not WorldLayout.inRectangle(from, zone.center, zone.size) and touches(from, to, zone)
		then
			table.insert(found, index)
		end
	end
	return found
end

-- Returns whether `point` is in none of `zones`; a zone's edge counts as inside.
function ZoneRules.isClear(point: Point, zones: { Zone }): boolean
	for _, zone in zones do
		if WorldLayout.inRectangle(point, zone.center, zone.size) then
			return false
		end
	end
	return true
end

-- Returns whether `zone` shares no ground with any of `zones`; two that only touch do not.
function ZoneRules.isApart(zone: Zone, zones: { Zone }): boolean
	for _, other in zones do
		if
			math.abs(zone.center.x - other.center.x) < (zone.size.x + other.size.x) / 2
			and math.abs(zone.center.z - other.center.z) < (zone.size.z + other.size.z) / 2
		then
			return false
		end
	end
	return true
end

-- Returns how near the step `from → to` passes `point`, in studs.
function ZoneRules.gap(point: Point, from: Point, to: Point): number
	local stepX, stepZ = to.x - from.x, to.z - from.z
	local square = stepX * stepX + stepZ * stepZ
	local along = (point.x - from.x) * stepX + (point.z - from.z) * stepZ
	local t = if square > 0 then math.clamp(along / square, 0, 1) else 0
	return math.sqrt((from.x + t * stepX - point.x) ^ 2 + (from.z + t * stepZ - point.z) ^ 2)
end

-- Returns `zones`, each `room` studs wider on every side.
function ZoneRules.grown(zones: { Zone }, room: number): { Zone }
	local wider: { Zone } = {}
	for _, zone in zones do
		local size = { x = zone.size.x + 2 * room, z = zone.size.z + 2 * room }
		table.insert(wider, { center = zone.center, size = size })
	end
	return wider
end

return ZoneRules
