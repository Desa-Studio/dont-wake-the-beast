--!strict
-- Sky: the light of each biome as the game has it (Config/Ambience), and its night.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)

type Light = Ambience.Ambience

local Sky = {}

-- The night to compare with the one of the game (Config/Ambience.Night): the same, with the floor brighter.
Sky.Proposal = {
	Brightness = 1.8,
	Ambient = Color3.new(0.44, 0.44, 0.62),
	OutdoorAmbient = Color3.new(0.44, 0.46, 0.68),
	Tint = Color3.fromRGB(222, 216, 255),
}

local air = Instance.new("Atmosphere")
local grade = Instance.new("ColorCorrectionEffect")
local box = Instance.new("Sky")

-- `name` is a biome, `"Night"` or `"GoldenNight"` as the game has them, or `"Proposal"`.
function Sky.set(name: string)
	local base = (Ambience :: any)[name] or Ambience.Stages[name] or Ambience.Night
	local light = table.clone(base) :: any
	for field, value in if name == "Proposal" then Sky.Proposal else {} do
		light[field] = value
	end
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
