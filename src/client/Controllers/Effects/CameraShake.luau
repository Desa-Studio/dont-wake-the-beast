--!strict
-- CameraShake: shakes the local camera through the CameraOffset of the local Humanoid, fading out.
-- The offset belongs to the Humanoid it was given to: it goes back to zero when the shake ends and
-- when the character changes in the middle of it. A weak shake never cuts a stronger one short.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)

local CameraShake = {}

-- The Humanoid it moves, how long the shake has left, how long it lasts and how wide it is.
local shaken: Humanoid? = nil
local left = 0
local total = 0
local studs = 0

local function stop()
	if shaken then
		shaken.CameraOffset = Vector3.zero
		shaken = nil
	end
end

-- Shakes the camera of `humanoid`: as a bump of the way does, or `strength` times that. One weaker than
-- what is left of the shake in course changes nothing.
function CameraShake.start(humanoid: Humanoid?, strength: EffectLooks.Shake?)
	local wide = BeastLook.ShakeStuds * if strength then strength.Studs else 1
	if humanoid ~= shaken then
		stop()
	elseif humanoid and wide < studs * left / total then
		return
	end
	shaken = humanoid
	total = BeastLook.ShakeSeconds * if strength then strength.Seconds else 1
	studs = wide
	left = total
end

-- Moves the shake on by `seconds`. `current` gives the Humanoid of the local character now; it is
-- asked only while something shakes.
function CameraShake.step(seconds: number, current: () -> Humanoid?)
	local humanoid = shaken
	if humanoid == nil then
		return
	end
	left -= seconds
	if left <= 0 or current() ~= humanoid then
		stop()
		return
	end
	local phase = (total - left) * BeastLook.ShakeSpeed
	humanoid.CameraOffset = Vector3.new(math.sin(phase), math.cos(phase), 0)
		* (studs * left / total)
end

return CameraShake
