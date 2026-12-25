--!strict
-- GoldenHourRules: when the Golden Hour is, from the clock of the servers alone, so that it begins and ends on all
-- of them at once (spec 012, AS). Whether there is one at all is for the switches to say.
local Config = require(script.Parent.Parent.Config.GoldenHour)
local Night = require(script.Parent.Parent.Config.Night)
local GoldenHour = require(script.Parent.Parent.Types.GoldenHour)

local WEEK = 7 * 86400

local GoldenHourRules = {}

-- Returns when the one there is at `now`, or the next one, starts and ends.
function GoldenHourRules.spanOf(now: number): (number, number)
	local week = math.floor((now - Config.StartsAt - Config.LastsSeconds) / WEEK) + 1
	local startsAt = week * WEEK + Config.StartsAt
	return startsAt, startsAt + Config.LastsSeconds
end

-- Returns the phase at `now`, or nil from its end to the day before the next one.
function GoldenHourRules.phaseAt(now: number): GoldenHour.Phase?
	local startsAt = GoldenHourRules.spanOf(now)
	if now >= startsAt then
		return "On"
	end
	return if now >= startsAt - Config.TellSeconds then "Soon" else nil
end

-- Returns whether the night `index` falls in one.
function GoldenHourRules.has(index: number): boolean
	return GoldenHourRules.phaseAt(index * Night.EverySeconds) == "On"
end

return GoldenHourRules
