--!strict
-- LooseRules: how long a loose beast lasts and how one that got away awake lands and runs across
-- the map, clear of its rocks and of what is solid of its fixed pieces.
local Landmarks = require(script.Parent.Parent.Config.Landmarks)
local Legendary = require(script.Parent.Parent.Config.Legendary)
local MapPieces = require(script.Parent.Parent.Config.MapPieces)
local Trip = require(script.Parent.Parent.Config.Trip)
local BeastRegistry = require(script.Parent.BeastRegistry)
local LandmarkRules = require(script.Parent.LandmarkRules)
local SpawnRules = require(script.Parent.SpawnRules)
local WorldLayout = require(script.Parent.WorldLayout)
local ZoneRules = require(script.Parent.ZoneRules)

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

-- Where loose beasts run: inside `bounds`, never in `outside`, the ground beside the strips, and out
-- of `rocks`, those of the seed and what is solid of the map, which count the room of a beast.
export type Ground = { read bounds: Zone, read outside: { Zone }, read rocks: { Zone } }

-- How far from the edge of a rock the middle of a loose beast stays, in studs: from the middle to a
-- corner of the biggest body, a Large one (decision D96), so none of it goes into the rock.
local BODY_ROOM = 3.2
-- Which way a beast gets away from whoever faces ahead, in order: diagonally ahead of them, beside
-- them and diagonally behind them. The first one clear of the rocks is taken.
local TURNS = table.freeze({ math.pi / 4, math.pi / 2, 3 * math.pi / 4 })

local LooseRules = {}

-- Returns when a beast of `species` that got loose at `escapedAt` disappears: LooseSeconds later, those
-- of Config/Legendary for a Legendary and those of Config/Trip for any other.
function LooseRules.expiresAt(escapedAt: number, species: string?): number
	local isLegendary = species ~= nil and BeastRegistry.get(species).rarity == "Legendary"
	return escapedAt + if isLegendary then Legendary.LooseSeconds else Trip.LooseSeconds
end

-- Returns a random direction on the ground, of length 1, from the caller's generator: within
-- LooseSpreadDegrees of `away` when it is given, and any at all without it.
function LooseRules.heading(rng: Random, away: Point?): Point
	local spread = if away then math.rad(Trip.LooseSpreadDegrees) else math.pi
	local ahead = if away then math.atan2(away.z, away.x) else 0
	local angle = ahead + rng:NextNumber(-spread, spread)
	return { x = math.cos(angle), z = math.sin(angle) }
end

-- Whether a beast may be at `point` of `ground`: in the map and out of the rocks.
local function isFree(point: Point, ground: Ground): boolean
	return ZoneRules.isClear(point, ground.outside) and ZoneRules.isClear(point, ground.rocks)
end

-- Returns the ground of the server whose seed is `seed`, for `escape` and `run`.
function LooseRules.ground(seed: number): Ground
	local rocks: { Zone } = LandmarkRules.solids(nil, Landmarks, MapPieces)
	for _, biome in WorldLayout.biomes() do
		local found = SpawnRules.rocks(seed, biome)
		table.move(found, 1, #found, #rocks + 1, rocks)
	end
	return {
		bounds = WorldLayout.bounds(),
		outside = WorldLayout.outside(),
		rocks = ZoneRules.grown(rocks, BODY_ROOM),
	}
end

-- Returns where a beast that gets away from someone at `from` who faces `facing`, of length 1,
-- lands, on `ground`, and which way it runs off: LooseDropStuds away on their right (`side` 1) or
-- their left (-1), so that they do not walk into it. It is diagonally ahead of them unless a rock is
-- there, and then the next of TURNS, on the other side if need be. With rocks all around, at `from`.
function LooseRules.escape(from: Point, facing: Point, side: number, ground: Ground): (Point, Point)
	local center, size = ground.bounds.center, ground.bounds.size
	for _, hand in { side, -side } do
		for _, turn in TURNS do
			local cos, sin = math.cos(turn), hand * math.sin(turn)
			local away =
				{ x = facing.x * cos - facing.z * sin, z = facing.z * cos + facing.x * sin }
			local x = from.x + away.x * Trip.LooseDropStuds
			local z = from.z + away.z * Trip.LooseDropStuds
			local landing = {
				x = math.clamp(x, center.x - size.x / 2, center.x + size.x / 2),
				z = math.clamp(z, center.z - size.z / 2, center.z + size.z / 2),
			}
			if isFree(landing, ground) then
				return landing, away
			end
		end
	end
	return from, { x = -facing.x, z = -facing.z }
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

-- Where a beast that runs `reach` studs from `from` along `heading` is, and where it heads then. It
-- bounces off the edges of `bounds`, so it never leaves them.
local function straight(from: Point, heading: Point, reach: number, bounds: Zone): (Point, Point)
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

-- Returns where a beast that runs from `from` along `heading` for `seconds`, at LooseRunSpeed, is
-- and where it heads then. It never leaves the bounds of `ground` nor goes into its `outside` and,
-- called every few studs, turns back there and at its rocks as if it bounced off the side it meets.
-- One that starts too close to a rock for its body runs straight on until it is clear.
function LooseRules.run(
	from: Point,
	heading: Point,
	seconds: number,
	ground: Ground
): (Point, Point)
	local reach = Trip.LooseRunSpeed * seconds
	local at, nextHeading = straight(from, heading, reach, ground.bounds)
	local isWedged = not ZoneRules.isClear(from, ground.rocks)
	if isFree(at, ground) or (isWedged and ZoneRules.isClear(at, ground.outside)) then
		return at, nextHeading
	end
	local back = { x = -heading.x, z = -heading.z }
	local bounces = { { x = heading.x, z = back.z }, { x = back.x, z = heading.z }, back }
	for _, bounce in bounces do
		at, nextHeading = straight(from, bounce, reach, ground.bounds)
		if isFree(at, ground) then
			return at, nextHeading
		end
	end
	return from, back
end

return LooseRules
