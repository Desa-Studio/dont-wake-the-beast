--!strict
-- ReachRules: which pieces of the map a player can make out from where they are, so that a phone draws
-- no others: those of the stage they are in and of the ones beside it, the small ones only from near.
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point

local ReachRules = {}

-- How many times its own size away a piece is still seen, and the least that is, in studs: with every
-- effect on and with the effects at their lowest.
local HIGH = { sizes = 13, least = 170 }
local LOW = { sizes = 7, least = 110 }
-- One that shows goes on showing this much farther, or it would come and go at the edge.
local HOLD = 1.12
-- The gate of a stage stands on its first studs and goes with the stage before it, which it closes.
local GATE = 15

-- How far into the world each stage starts, in order. They never change, and a client asks for thousands of
-- pieces a second.
local STARTS: { number } = {}
for index, biome in WorldLayout.biomes() do
	STARTS[index] = WorldLayout.biome(biome).start
end
table.freeze(STARTS)

-- Returns the place of the depth `z` in the order of the map: 0 for the base, 1 for the first stage.
function ReachRules.stageOf(z: number): number
	local order = 0
	for index, start in STARTS do
		if -z >= start then
			order = index
		end
	end
	return order
end

-- Returns whether a piece `size` studs from corner to corner, at `at`, shows to a player at `from`, who
-- sees it already or not (`shown`). `isLow` with the effects at their lowest.
function ReachRules.isSeen(
	from: Point,
	at: Point,
	size: number,
	shown: boolean,
	isLow: boolean
): boolean
	if math.abs(ReachRules.stageOf(from.z) - ReachRules.stageOf(at.z + GATE)) > 1 then
		return false
	end
	local limit = if isLow then LOW else HIGH
	local reach = math.max(limit.least, limit.sizes * size) + size / 2
	if shown then
		reach *= HOLD
	end
	local x, z = at.x - from.x, at.z - from.z
	return x * x + z * z <= reach * reach
end

return ReachRules
