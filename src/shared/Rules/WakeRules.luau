--!strict
-- WakeRules: what the Sleep bars say in seconds at the end (spec 012, BG): which beast wakes up first, and in how
-- many. A percent says little by then: some beasts lose four times as much as others each second.
local Config = require(script.Parent.Parent.Config.Danger)
local TripTypes = require(script.Parent.Parent.Types.Trip)
local SleepRules = require(script.Parent.SleepRules)

-- What matters of a bar here: TripTypes.TripBeast is one.
type Bar = TripTypes.SleepState & { read isKept: boolean? }

local WakeRules = {}

-- The index of the beast of `states` that wakes up first after `now`, the first of equals; nil when none does, as
-- with bars that do not fall, stop before they are empty or are empty already.
function WakeRules.first(states: { Bar }, now: number): number?
	local first: number?, least = nil, math.huge
	for index, state in states do
		local at = SleepRules.emptyAt(state)
		if not state.isKept and at > now and at < least then
			first, least = index, at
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

return WakeRules
