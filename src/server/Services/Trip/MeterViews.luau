--!strict
-- MeterViews: what the bars of a cargo look like from outside Meters: the view each carrier's
-- client gets, the weight and restlessness of the load, and whether a Calm has anything to raise.
-- Pure reads of the bars Meters hands over; only Meters uses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WakeRules = require(ReplicatedStorage.Shared.Rules.WakeRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

-- One carried beast: its bar, the drain it falls at when nothing holds it, the mood its model
-- shows and the value its bar stops at, if it may not reach 0.
export type Bar = {
	id: string,
	species: string,
	size: Beast.Size?,
	state: TripTypes.SleepState,
	baseRate: number,
	mood: TripTypes.Mood,
	floor: number?,
}

-- What the bar of a beast that sleeps shows at least while it is held and does not say so.
local LAST_BIT = 1

local MeterViews = {}

-- A carried beast as its carrier's client sees it.
function MeterViews.viewOf(bar: Bar): TripTypes.TripBeast
	local state = bar.state
	return {
		id = bar.id,
		species = bar.species,
		value = state.value,
		at = state.at,
		rate = state.rate,
		isKept = if bar.floor then true else nil,
	}
end

-- The view of each of `bars`, in order.
function MeterViews.views(bars: { Bar }): { TripTypes.TripBeast }
	local views = {}
	for _, bar in bars do
		table.insert(views, MeterViews.viewOf(bar))
	end
	return views
end

-- The same at `now` for who does not see what holds `bars`: as if they had fallen for `seconds`, at `factor`
-- times their drain, and went on falling. It is held, so none that sleeps shows awake: its bar stays at the last bit.
function MeterViews.falling(
	bars: { Bar },
	factor: number,
	seconds: number,
	now: number
): { TripTypes.TripBeast }
	local views = {}
	for _, bar in bars do
		local rate, meter = bar.baseRate * factor, SleepRules.meterAt(bar.state, now)
		local floor, least = bar.floor, math.min(LAST_BIT, meter)
		local value = math.max(floor or least, meter - rate * seconds)
		table.insert(views, {
			id = bar.id,
			species = bar.species,
			value = value,
			at = now,
			rate = if floor and value <= floor then 0 else rate,
			least = if floor == nil and meter > 0 then least else nil,
			isKept = if bar.floor then true else nil,
		})
	end
	return views
end

-- How much `bars` weigh and whether any of them is restless at `now`.
function MeterViews.load(bars: { Bar }, now: number): TripTypes.Load
	local weight, restless = 0, false
	for _, bar in bars do
		weight += SizeRules.weight(bar.species, bar.size)
		restless = restless or SleepRules.stateOf(SleepRules.meterAt(bar.state, now)) ~= "Asleep"
	end
	return { weight = weight, restless = restless }
end

-- Whether any of `bars` is below SleepMax at `now`: something a Calm can raise.
function MeterViews.belowMax(bars: { Bar }, now: number): boolean
	for _, bar in bars do
		if SleepRules.meterAt(bar.state, now) < Config.SleepMax then
			return true
		end
	end
	return false
end

-- Whether `bar` is, at `now`, at or under the value it stops at.
function MeterViews.isAtFloor(bar: Bar, now: number): boolean
	return bar.floor ~= nil and SleepRules.meterAt(bar.state, now) <= bar.floor
end

-- The seconds until `bar`, falling at `factor` times its drain, is empty from `now`; math.huge for one that
-- stops before. What holds it now does not count.
function MeterViews.left(bar: Bar, factor: number, now: number): number
	local rate = bar.baseRate * factor
	if bar.floor ~= nil or rate <= 0 then
		return math.huge
	end
	return SleepRules.meterAt(bar.state, now) / rate
end

-- The bar of `bars` that a Calm raises at `now`: the one its player reads (WakeRules.calmed), which is as falling
-- shows them. `factor` is 0 while none counts its seconds, and `seconds` 0 unless what holds them does not say so.
function MeterViews.calmed(bars: { Bar }, factor: number, seconds: number, now: number): Bar?
	-- Reason: a TripBeast is a bar with a name; a list of one is not a list of the other.
	local seen = MeterViews.falling(bars, factor, seconds, now) :: any
	local index = WakeRules.calmed(seen, now)
	return if index then bars[index] else nil
end

return MeterViews
