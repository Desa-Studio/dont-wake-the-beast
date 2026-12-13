--!strict
-- MovementRules: turns Speed and the weight a player carries into a walking speed, and decides
-- whether a beast reaches home asleep, just in time or too heavy for that player.
-- `walkFactor` already includes Sprint and a restless beast: apply it as it is, never Sprint again.
-- The indicator takes the Speed of the player who looks and the weight and drain of the species.
local Movement = require(script.Parent.Parent.Config.Movement)
local Trip = require(script.Parent.Parent.Config.Trip)

export type Indicator = "reach" | "tight" | "heavy"

export type Pace = {
	read speed: number,
	read weight: number,
	read sprinting: boolean,
	read restless: boolean,
	-- Whether the player stands in mud (decision D80); nil counts as no mud.
	read mud: boolean?,
}

local MovementRules = {}

-- Raises a named error when `value` is NaN, infinite or below `min`. A bad number from a caller
-- is a bug: the result would be NaN or a speed-up, and the server sets that speed every cycle.
local function requireFinite(name: string, value: number, min: number)
	if not (value >= min and value < math.huge) then
		error(`MovementRules: {name} must be a finite number of at least {min}, got {value}`, 3)
	end
end

-- Returns how much faster than a new player someone with `speed` walks: 1 at Speed 0, 2 at
-- SpeedHalf, and closer to MaxFactor the higher it grows, without reaching it.
function MovementRules.speedFactor(speed: number): number
	requireFinite("speed", speed, 0)
	return 1 + (Movement.MaxFactor - 1) * speed / (speed + Movement.SpeedHalf)
end

-- Returns the studs per second of a player with `speed` who carries nothing.
function MovementRules.walkSpeed(speed: number): number
	return Movement.BaseWalkSpeed * MovementRules.speedFactor(speed)
end

-- Returns the share of the speed left to a player with `speed` who carries `weight`: the more
-- Speed, the more weight before it shows, and never below MinFactor.
function MovementRules.loadFactor(speed: number, weight: number): number
	requireFinite("speed", speed, 0)
	requireFinite("weight", weight, 0)
	local capacity = Movement.CarryBase + Movement.CarryPerSpeed * speed
	return math.max(Movement.MinFactor, 1 - weight / capacity)
end

-- Returns the factor of the base speed a player walks at: Speed, weight, Sprint and a restless
-- beast together, kept within [MinFactor, MaxFactor]. Mud then takes MudSlow of that, after the
-- cap, so that it takes the same share of the top speed, and never below MinFactor (D80).
function MovementRules.walkFactor(pace: Pace): number
	local factor = MovementRules.speedFactor(pace.speed)
		* MovementRules.loadFactor(pace.speed, pace.weight)
	if pace.sprinting then
		factor *= Trip.SprintSpeed
	end
	if pace.restless then
		factor *= 1 - Trip.RestlessSlow
	end
	factor = math.clamp(factor, Movement.MinFactor, Movement.MaxFactor)
	if pace.mud then
		factor = math.max(factor * (1 - Trip.MudSlow), Movement.MinFactor)
	end
	return factor
end

-- Returns the studs per second of a player who walks without Sprint.
local function walkingSpeed(speed: number, weight: number, restless: boolean): number
	local pace: Pace = { speed = speed, weight = weight, sprinting = false, restless = restless }
	return Movement.BaseWalkSpeed * MovementRules.walkFactor(pace)
end

-- Returns the Sleep a beast of `weight` and `drain` per second would have after `distance` studs
-- carried by a player with `speed`, walking without Sprint. Once the bar reaches RestlessAt the
-- beast slows its carrier down for the rest of the way. Bumps do not count. The result goes
-- below 0 when the beast would wake up on the way.
function MovementRules.estimateSleep(
	speed: number,
	weight: number,
	drain: number,
	distance: number
): number
	requireFinite("drain", drain, 0)
	requireFinite("distance", distance, 0)
	local asleepSpeed = walkingSpeed(speed, weight, false)
	local sleep = Trip.SleepMax - drain * distance / asleepSpeed
	if sleep >= Trip.RestlessAt then
		return sleep
	end
	-- The bar crosses RestlessAt on the way, so drain is above 0 here.
	local asleepDistance = asleepSpeed * (Trip.SleepMax - Trip.RestlessAt) / drain
	local restlessSpeed = walkingSpeed(speed, weight, true)
	return Trip.RestlessAt - drain * (distance - asleepDistance) / restlessSpeed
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
