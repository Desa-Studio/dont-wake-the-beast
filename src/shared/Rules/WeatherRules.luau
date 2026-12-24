--!strict
-- WeatherRules: which stage has its weather, which one and how strong, from the clock of the servers
-- alone, as the night: every client sees the same one without being told (spec 007, W1). The stages
-- take turns between a night and the next.
local Config = require(script.Parent.Parent.Config.Weather)
local NightRules = require(script.Parent.NightRules)
local Night = require(script.Parent.Parent.Config.Night)

export type Weather = {
	read kind: Config.Kind,
	-- How much of it there is, from 0 to 1: it comes in and goes out in Config.FadeSeconds.
	read share: number,
	read startsAt: number,
	read endsAt: number,
}

local WeatherRules = {}

-- Whether the turn from `startsAt` to `endsAt`, after the night `index`, would touch the Giant awake.
local function meetsGiant(index: number, startsAt: number, endsAt: number): boolean
	if index % Config.GiantEvery ~= 0 then
		return false
	end
	local _, dawnAt = NightRules.spanOf(index)
	local wakesAt = dawnAt + Config.GiantAfter
	return startsAt < wakesAt + Config.GiantLasts and endsAt > wakesAt
end

-- Returns the stage whose turn it is at `now`, in seconds of the clock of the servers, and when that turn
-- starts; nil between two of them. There are fewer turns in a night than stages, so each night moves
-- them on and none has always the same one.
function WeatherRules.stageAt(now: number): (string?, number)
	local index = math.floor(now / Night.EverySeconds)
	local firstAt = index * Night.EverySeconds + Config.FirstSeconds
	local turn = math.floor((now - firstAt) / Config.LastsSeconds)
	local startsAt = firstAt + turn * Config.LastsSeconds
	if turn < 0 or turn >= Config.Turns then
		return nil, startsAt
	elseif meetsGiant(index, startsAt, startsAt + Config.LastsSeconds) then
		return nil, startsAt
	end
	return Config.Order[(index * Config.Turns + turn) % #Config.Order + 1], startsAt
end

-- Returns the weather of `stage` at `now`, or nil while it has none.
function WeatherRules.at(now: number, stage: string): Weather?
	local current, startsAt = WeatherRules.stageAt(now)
	local kind = Config.Kinds[stage]
	if current ~= stage or kind == nil then
		return nil
	end
	local endsAt = startsAt + Config.LastsSeconds
	local share = math.min(now - startsAt, endsAt - now) / Config.FadeSeconds
	return table.freeze({
		kind = kind,
		share = math.clamp(share, 0, 1),
		startsAt = startsAt,
		endsAt = endsAt,
	})
end

return WeatherRules
