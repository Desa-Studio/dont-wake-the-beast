--!strict
-- SleepRules: the sleep bar of a carried beast as a function of time, what bumps and Calm do to
-- it, when it stops and the mood it shows. Every instant is server time and arrives as `now`.
local Trip = require(script.Parent.Parent.Config.Trip)
local TripTypes = require(script.Parent.Parent.Types.Trip)

type SleepState = TripTypes.SleepState
type Mood = TripTypes.Mood

-- The seconds left of a beast that should be awake and is not.
local ABOUT_TO = 0.01

local SleepRules = {}

local function make(value: number, at: number, rate: number): SleepState
	return table.freeze({ value = value, at = at, rate = rate })
end

-- A bar holding `value` (kept between 0 and SleepMax) at `now` that falls by `rate` points per
-- second.
function SleepRules.start(value: number, now: number, rate: number): SleepState
	return make(math.clamp(value, 0, Trip.SleepMax), now, rate)
end

-- The bar at `now`, between 0 and SleepMax. A moment before `state.at` (a client behind the
-- server) reads `state.value`. Never below what the state says it does not go under.
function SleepRules.meterAt(state: SleepState, now: number): number
	local elapsed = math.max(0, now - state.at)
	return math.clamp(state.value - state.rate * elapsed, state.least or 0, Trip.SleepMax)
end

-- The bar after a bump at `now` that takes `loss` points (0 or more), never below 0.
function SleepRules.bump(state: SleepState, now: number, loss: number): SleepState
	if not (loss >= 0) then
		error(`SleepRules.bump: loss must be 0 or more, got {loss}`)
	end
	local value = math.max(0, SleepRules.meterAt(state, now) - loss)
	return make(value, now, state.rate)
end

-- The bar after a Calm completed at `now`: CalmGain points more, never above SleepMax.
function SleepRules.calm(state: SleepState, now: number): SleepState
	local value = math.min(Trip.SleepMax, SleepRules.meterAt(state, now) + Trip.CalmGain)
	return make(value, now, state.rate)
end

-- The points a bar lost at once from `before` to `after`, two states of the same beast: a bump, and not what
-- the time took. 0 when it lost none or won some.
function SleepRules.lost(before: SleepState, after: SleepState): number
	return math.max(0, SleepRules.meterAt(before, after.at) - SleepRules.meterAt(after, after.at))
end

-- The bar stopped at `now`: in the own delivery zone and during a Calm (decision D58).
function SleepRules.pause(state: SleepState, now: number): SleepState
	return make(SleepRules.meterAt(state, now), now, 0)
end

-- The bar falling again by `rate` from `now`.
function SleepRules.resume(state: SleepState, now: number, rate: number): SleepState
	return make(SleepRules.meterAt(state, now), now, rate)
end

-- The bar given how many causes stop it at `now` (the own delivery zone, each Calm on it: D58):
-- stopped while `holds` is above 0, falling by `baseRate` from `now` once it is 0. A call that
-- does not change whether the bar is stopped returns the same state.
function SleepRules.hold(
	state: SleepState,
	now: number,
	baseRate: number,
	holds: number
): SleepState
	if not (holds >= 0) then
		error(`SleepRules.hold: holds must be 0 or more, got {holds}`)
	end
	local rate = if holds > 0 then 0 else baseRate
	if state.rate == rate then
		return state
	end
	return SleepRules.resume(state, now, rate)
end

-- The drain of a species (0 or more) slowed by `reduction` (Soft Grip), which must be in [0, 1).
function SleepRules.rateFor(drain: number, reduction: number): number
	if not (drain >= 0) then
		error(`SleepRules.rateFor: drain must be 0 or more, got {drain}`)
	end
	if not (reduction >= 0 and reduction < 1) then
		error(`SleepRules.rateFor: reduction must be in [0, 1), got {reduction}`)
	end
	return drain * (1 - reduction)
end

-- What the bar of a beast left asleep, which held `value`, holds when somebody takes it up.
function SleepRules.kept(value: number): number
	return math.clamp(value, Trip.LooseSleepLeast, Trip.LooseSleep)
end

-- The mood a bar shows: Asleep above RestlessAt, Restless above 0, Awake at 0.
function SleepRules.stateOf(meter: number): Mood
	if meter > Trip.RestlessAt then
		return "Asleep"
	end
	if meter > 0 then
		return "Restless"
	end
	return "Awake"
end

-- The moment the bar reaches 0; math.huge while it does not fall.
function SleepRules.emptyAt(state: SleepState): number
	if state.rate <= 0 then
		return math.huge
	end
	return state.at + state.value / state.rate
end

-- The seconds from `now` until the bar is empty: 0 or less once it is, and math.huge while it does not fall. One that
-- should be empty and is told not to be yet (`least`) is always about to.
function SleepRules.leftAt(state: SleepState, now: number): number
	return math.max(SleepRules.emptyAt(state) - now, if state.least then ABOUT_TO else -math.huge)
end

return SleepRules
