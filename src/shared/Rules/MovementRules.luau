--!strict
-- MovementRules: turns Speed and the weight a player carries into a walking speed, and decides
-- whether a beast reaches home asleep, just in time or too heavy for that player.
local Movement = require(script.Parent.Parent.Config.Movement)
local Trip = require(script.Parent.Parent.Config.Trip)

export type Indicator = "reach" | "tight" | "heavy"

export type Pace = {
	read speed: number,
	read weight: number,
	read sprinting: boolean,
	read restless: boolean,
}

local MovementRules = {}

-- Returns how much faster than a new player someone with `speed` walks: 1 at Speed 0, 2 at
-- SpeedHalf, and closer to MaxFactor the higher it grows, without reaching it.
function MovementRules.speedFactor(speed: number): number
	return 1 + (Movement.MaxFactor - 1) * speed / (speed + Movement.SpeedHalf)
end

-- Returns the studs per second of a player with `speed` who carries nothing.
function MovementRules.walkSpeed(speed: number): number
	return Movement.BaseWalkSpeed * MovementRules.speedFactor(speed)
end

-- Returns the share of the speed left to a player with `speed` who carries `weight`: the more
-- Speed, the more weight before it shows, and never below MinFactor.
function MovementRules.loadFactor(speed: number, weight: number): number
	local capacity = Movement.CarryBase + Movement.CarryPerSpeed * speed
	return math.max(Movement.MinFactor, 1 - weight / capacity)
end

-- Returns the factor of the base speed a player walks at: Speed, weight, Sprint and a restless
-- beast together, kept within [MinFactor, MaxFactor].
function MovementRules.walkFactor(pace: Pace): number
	local factor = MovementRules.speedFactor(pace.speed)
		* MovementRules.loadFactor(pace.speed, pace.weight)
	if pace.sprinting then
		factor *= Trip.SprintSpeed
	end
	if pace.restless then
		factor *= 1 - Trip.RestlessSlow
	end
	return math.clamp(factor, Movement.MinFactor, Movement.MaxFactor)
end

-- Returns the Sleep a beast of `weight` and `drain` per second would have after `distance` studs
-- carried by a player with `speed`, walking without Sprint and before it turns restless. Bumps do
-- not count. The result goes below 0 when the beast would wake up on the way.
function MovementRules.estimateSleep(
	speed: number,
	weight: number,
	drain: number,
	distance: number
): number
	local pace: Pace = { speed = speed, weight = weight, sprinting = false, restless = false }
	local studsPerSecond = Movement.BaseWalkSpeed * MovementRules.walkFactor(pace)
	return Trip.SleepMax - drain * distance / studsPerSecond
end

-- Returns the mark a player with `speed` sees on a beast `distance` studs from their delivery
-- zone: reach if it arrives still asleep, tight if it arrives restless, heavy if it wakes up.
function MovementRules.indicator(
	speed: number,
	weight: number,
	drain: number,
	distance: number
): Indicator
	local sleep = MovementRules.estimateSleep(speed, weight, drain, distance)
	if sleep > Trip.RestlessAt then
		return "reach"
	end
	if sleep > 0 then
		return "tight"
	end
	return "heavy"
end

return MovementRules
