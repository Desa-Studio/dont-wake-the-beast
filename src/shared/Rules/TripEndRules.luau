--!strict
-- TripEndRules: why a beast woke up, what comforts whoever lost it and what arriving just in time pays
-- (spec 007, J2).
local Config = require(script.Parent.Parent.Config.TripEnd)
local Economy = require(script.Parent.Parent.Types.Economy)
local TripTypes = require(script.Parent.Parent.Types.Trip)
local EconomyRules = require(script.Parent.EconomyRules)
local TreadmillRules = require(script.Parent.TreadmillRules)

-- How many times each cause hit a trip and the points it took from a bar.
export type Tally = { [TripTypes.LossCause]: { count: number, points: number } }
export type Point = { read x: number, read z: number }

-- What each hazard is for the player: a mother is a wild beast.
local CAUSES: { [TripTypes.Hazard]: TripTypes.LossCause } =
	{ pothole = "holes", rock = "rocks", jump = "jumps", ram = "rams", guard = "rams" }
table.freeze(CAUSES)
-- Of two that took the same, the first.
local ORDER: { TripTypes.LossCause } = { "rams", "rocks", "holes", "jumps" }
table.freeze(ORDER)

local TripEndRules = {}

-- Adds to `tally` one `hazard` that took `points`.
function TripEndRules.note(tally: Tally, hazard: TripTypes.Hazard, points: number)
	local cause = CAUSES[hazard]
	local row = tally[cause] or { count = 0, points = 0 }
	row.count += 1
	row.points += points
	tally[cause] = row
end

-- How many times all the hazards of `tally` hit.
function TripEndRules.hits(tally: Tally): number
	local hits = 0
	for _, row in tally do
		hits += row.count
	end
	return hits
end

-- What woke a beast up, and how many times it hit: what took the most, or the Speed of the player when
-- all the hazards took less than BlameFrom.
function TripEndRules.causeOf(tally: Tally): (TripTypes.LossCause, number)
	local total, worst, count, most = 0, "speed" :: TripTypes.LossCause, 0, 0
	for _, cause in ORDER do
		local row = tally[cause]
		if row then
			total += row.points
			if row.points > most then
				worst, count, most = cause, row.count, row.points
			end
		end
	end
	if total < Config.BlameFrom then
		return "speed", 0
	end
	return worst, count
end

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Whether a beast taken at `from` and lost at `at` was on its way `home` for long enough to comfort
-- its player.
function TripEndRules.gotFar(from: Point, at: Point, home: Point): boolean
	return distance(from, home) - distance(at, home) >= Config.ComfortStuds
end

-- The Speed that comforts a player whose treadmill is of `level`.
function TripEndRules.comfort(level: number): number
	return TreadmillRules.gainPerSecond(level, 1, false, false) * Config.ComfortSeconds
end

-- Whether a beast with `seconds` left before it wakes up is about to.
function TripEndRules.isClose(seconds: number): boolean
	return seconds <= Config.CloseSeconds
end

-- The coins that bringing `entry` home just in time pays.
function TripEndRules.closeCoins(entry: Economy.PenEntry): number
	return math.floor(EconomyRules.beastRate(entry) * Config.CloseCoinSeconds)
end

return TripEndRules
