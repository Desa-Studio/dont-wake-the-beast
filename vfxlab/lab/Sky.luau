--!strict
-- Sky: the light of each biome as the game has it (Config/Ambience), and its night.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)

type Light = Ambience.Ambience

local Sky = {}

local air = Instance.new("Atmosphere")
local grade = Instance.new("ColorCorrectionEffect")
local box = Instance.new("Sky")

-- The light called `name`: a biome, `"Night"` or `"GoldenNight"`, as the game has them.
local function lightOf(name: string): any
	return Ambience.Stages[name] or (Ambience :: any)[name]
end

-- Whether there is a light called `name`.
function Sky.has(name: string): boolean
	local light = lightOf(name)
	return type(light) == "table" and light.ClockTime ~= nil
end

function Sky.set(name: string)
	local light = lightOf(name)
	local atmosphere, effect, sky = air, grade, box
	air.Parent, grade.Parent, box.Parent = Lighting, Lighting, Lighting
	Lighting.ClockTime = light.ClockTime
	Lighting.Brightness = light.Brightness
	Lighting.Ambient = light.Ambient
	Lighting.OutdoorAmbient = light.OutdoorAmbient
	Lighting.ColorShift_Top = light.Shift
	atmosphere.Density, atmosphere.Haze = light.Density, light.Haze
	atmosphere.Color, atmosphere.Decay = light.Air, light.Decay
	effect.TintColor, effect.Saturation = light.Tint, light.Saturation
	sky.StarCount = light.Stars or 0
	local pictures = light.Sky
	sky.SkyboxFt, sky.SkyboxBk, sky.SkyboxLf, sky.SkyboxRt =
		pictures.Side, pictures.Side, pictures.Side, pictures.Side
	sky.SkyboxUp, sky.SkyboxDn = pictures.Up, pictures.Down
end

return Sky
