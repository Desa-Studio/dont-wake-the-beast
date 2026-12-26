--!strict
-- WakeRules: what the Sleep bars say in seconds at the end (spec 012, BG): which beast wakes up first, and in how
-- many. A percent says little by then: some beasts lose four times as much as others each second. And which one a
-- Calm raises, the same (BH).
local Config = require(script.Parent.Parent.Config.Danger)
local Trip = require(script.Parent.Parent.Config.Trip)
local TripTypes = require(script.Parent.Parent.Types.Trip)
local SleepRules = require(script.Parent.SleepRules)

-- What matters of a bar here: TripTypes.TripBeast is one.
type Bar = TripTypes.SleepState & { read isKept: boolean? }

-- Where the turns of each kind of beast begin, those with seconds to count from 0: each is further than any of the
-- kind before (WakeRules.turnOf).
local CALM, KEPT, FULL = 1000, 2000, 3000

local WakeRules = {}

-- The index of the beast of `states` that wakes up first after `now`, the first of equals; nil when none does, as
-- with bars that do not fall, stop before they are empty or are empty already.
function WakeRules.first(states: { Bar }, now: number): number?
	local first: number?, least = nil, math.huge
	for index, state in states do
		local left = SleepRules.leftAt(state, now)
		if not state.isKept and left > 0 and left < least then
			first, least = index, left
		end
	end
	return first
end

-- The seconds to say of a beast that wakes up in `left`, rounded up as the red of the danger begins with its number;
-- nil while there are too many to count. `said` is what was said last of the same beast, and stays when there is
-- only a hair more: the number does not go up and down by itself.
function WakeRules.count(left: number, said: number?): number?
	local seconds = math.ceil(left)
	if said and seconds > said and left - said < Config.CountSlack then
		return said
	end
	return if left <= Config.CountSeconds then math.max(seconds, 1) else nil
end

-- The turn of a beast for a Calm, the smallest first: `value` is what its bar holds, `left` the seconds until it is
-- empty, 0 if it is awake and math.huge if it does not fall, and `isKept` whether it does not get to wake up. First
-- those with seconds to count, by their seconds; then the lowest, since what a pothole takes is the same for all; then
-- those that do not get to wake up; and last those with no room for all that a Calm gives, the lowest first.
function WakeRules.turnOf(value: number, left: number, isKept: boolean?): number
	if value > Trip.SleepMax - Trip.CalmGain then
		return FULL + value
	elseif isKept then
		return KEPT + value
	elseif left <= Config.CountSeconds + Config.CountSlack then
		return left
	end
	return CALM + value
end

-- The seconds until a bar of `value` that loses `rate` each second is empty.
local function leftOf(value: number, rate: number): number
	if value <= 0 then
		return 0
	end
	return if rate <= 0 then math.huge else value / rate
end

-- The index of the beast of `states` that a Calm raises at `now`, the first of equals; nil without any.
function WakeRules.calmed(states: { Bar }, now: number): number?
	local best: number?, least = nil, math.huge
	for index, state in states do
		local value = SleepRules.meterAt(state, now)
		local turn = WakeRules.turnOf(value, leftOf(value, state.rate), state.isKept)
		if turn < least then
			best, least = index, turn
		end
	end
	return best
end

return WakeRules
