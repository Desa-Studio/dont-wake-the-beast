--!strict
-- UnrestRules: what a beast that sleeps badly lets see before it wakes up (spec 007, A1): an ear, then an eye
-- and a growl, then a struggle, at the same values of its bar that its carrier reads on the screen.
local Tantrums = require(script.Parent.Parent.Config.Tantrums)

-- How near it is to waking up.
export type Stage = "Calm" | "Ear" | "Eye" | "Struggle"

local UNREST = Tantrums.Unrest
local TURN = 2 * math.pi

local UnrestRules = {}

-- What shows with the bar at `value`.
function UnrestRules.stageOf(value: number): Stage
	if value <= UNREST.StruggleAt then
		return "Struggle"
	elseif value <= UNREST.EyeAt then
		return "Eye"
	end
	return if value <= UNREST.EarAt then "Ear" else "Calm"
end

-- What shows of the beast of somebody else in `mood`, the only thing the server tells of its bar.
function UnrestRules.stageOfMood(mood: unknown): Stage
	if mood == "Awake" then
		return "Struggle"
	end
	return if mood == "Restless" then "Eye" else "Calm"
end

-- How strong something is that lasts `length` seconds every `every`: up and down again, and 0 in between.
local function pulse(seconds: number, every: number, length: number): number
	local since = seconds % every
	return if since < length then math.sin(math.pi * since / length) else 0
end

-- How the whole body is off its place `seconds` into `stage`, `power` times as big.
function UnrestRules.gesture(stage: Stage, seconds: number, power: number): CFrame
	if stage == "Ear" then
		local wince = pulse(seconds, UNREST.EarEvery, UNREST.EarSeconds)
		return CFrame.Angles(0, 0, math.rad(UNREST.Wince * power * wince))
	elseif stage == "Eye" then
		local growl = pulse(seconds, UNREST.GrowlEvery, UNREST.GrowlSeconds)
		local shake = math.sin(TURN * UNREST.GrowlsPerSecond * seconds)
		return CFrame.Angles(0, 0, math.rad(UNREST.GrowlTurn * power * growl * shake))
	elseif stage == "Struggle" then
		local phase = TURN * UNREST.StrugglesPerSecond * seconds
		local turn = math.rad(UNREST.StruggleTurn * power)
		-- Two beats that do not go together, so that it never looks like a pendulum.
		local roll, pitch = math.sin(phase), 0.6 * math.sin(1.7 * phase)
		local up = UNREST.StruggleStuds * power * math.abs(math.sin(phase))
		return CFrame.new(0, up, 0) * CFrame.Angles(turn * pitch, 0, turn * roll)
	end
	return CFrame.identity
end

-- How far, in degrees, an ear is turned `seconds` into `stage`.
function UnrestRules.ear(stage: Stage, seconds: number): number
	if stage == "Calm" then
		return 0
	end
	local flick = pulse(seconds, UNREST.EarEvery, UNREST.EarSeconds)
	if flick <= 0 then
		return 0
	end
	return UNREST.EarTurn * flick * math.sin(3 * math.pi * (seconds % UNREST.EarEvery))
end

-- How open an eye is `seconds` into `stage`, from 0 to 1.
function UnrestRules.eye(stage: Stage, seconds: number): number
	local most = if stage == "Struggle" then 1 elseif stage == "Eye" then UNREST.HalfOpen else 0
	return most * math.clamp(seconds / UNREST.EyeSeconds, 0, 1)
end

-- How many degrees to its left somebody at `at`, who faces -Z, turns to look at `target`, up to `most`
-- each way.
function UnrestRules.towards(at: CFrame, target: Vector3, most: number): number
	local way = at:PointToObjectSpace(target)
	return math.clamp(math.deg(math.atan2(-way.X, -way.Z)), -most, most)
end

return UnrestRules
