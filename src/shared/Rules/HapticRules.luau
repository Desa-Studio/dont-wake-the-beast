--!strict
-- HapticRules: which beat of the heart it is time for, and whether a vibration may play over the last one
-- (spec 013). Every instant arrives as `now`, in seconds.
local Haptics = require(script.Parent.Parent.Config.Haptics)
local Haptic = require(script.Parent.Parent.Types.Haptic)

-- The last vibration the player felt and when each one was last felt.
export type Felt = {
	read last: Haptic.Name?,
	read at: { [Haptic.Name]: number },
}

local HapticRules = {}

-- The beat of the heart with `left` seconds until the beast wakes up, counted down to 1, the last one; nil
-- while the heart is quiet: it is far off, or awake already.
function HapticRules.beatOf(left: number): number?
	if not (left > 0 and left <= Haptics.HeartSeconds) then
		return nil
	end
	return math.ceil(left / Haptics.BeatSeconds)
end

-- How many seconds the vibration `name` lasts.
function HapticRules.secondsOf(name: Haptic.Name): number
	local points = Haptics.Vibrations[name].Points
	return points[#points].Ms / 1000
end

-- Whether `name` may play at `now`: it did not within its gap, and nothing above it is still felt.
function HapticRules.mayPlay(name: Haptic.Name, felt: Felt, now: number): boolean
	local vibration, before = Haptics.Vibrations[name], felt.at[name]
	if before and now - before < vibration.GapSeconds then
		return false
	end
	local last = felt.last
	local lastAt = if last then felt.at[last] else nil
	if last == nil or lastAt == nil or now - lastAt >= HapticRules.secondsOf(last) then
		return true
	end
	return vibration.Rank > Haptics.Vibrations[last].Rank
end

return HapticRules
