--!strict
-- Vibration: the vibrations of Config/Haptics on the phone or the gamepad of the local player (spec 013).
-- Where there is no motor, or Roblox has them turned off, the engine does nothing. Each one is made once and
-- kept: destroying an effect as it ended crashed the engine in November 2025.
local Workspace = game:GetService("Workspace")

local Haptics = require(script.Parent.Parent.Config.Haptics)
local Haptic = require(script.Parent.Parent.Types.Haptic)

local FOLDER_NAME = "Vibrations"

local Vibration = {}

local effects: { [Haptic.Name]: HapticEffect } = {}
local folder: Folder? = nil
local last: HapticEffect? = nil

-- The effect of `name`, made the first time it is asked for. It has to be in the world to be felt.
function Vibration.effectOf(name: Haptic.Name): HapticEffect
	local known = effects[name]
	if known then
		return known
	end
	local keys = {}
	for _, point in Haptics.Vibrations[name].Points do
		local key = FloatCurveKey.new(point.Ms, point.Strength, Enum.KeyInterpolationMode.Linear)
		table.insert(keys, key)
	end
	local effect = Instance.new("HapticEffect")
	effect.Name = name
	effect.Type = Enum.HapticEffectType.Custom
	effect:SetWaveformKeys(keys)
	local home = folder or Instance.new("Folder")
	home.Name = FOLDER_NAME
	home.Parent = Workspace
	folder = home
	effect.Parent = home
	effects[name] = effect
	return effect
end

-- Plays `name` from its start, over the one before.
function Vibration.play(name: Haptic.Name)
	local effect = Vibration.effectOf(name)
	if last then
		last:Stop()
	end
	last = effect
	effect:Play()
end

return Vibration
