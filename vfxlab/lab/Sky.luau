--!strict
-- Sky: the light of each biome as the game has it (Config/Ambience), and the night of recipe 6 over it.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)

type Light = Ambience.Ambience

local Sky = {}

-- What a night changes of the light of any biome.
Sky.Night = {
	Brightness = 0.9,
	Ambient = Color3.new(0.3, 0.3, 0.46),
	OutdoorAmbient = Color3.new(0.28, 0.29, 0.48),
	Shift = Color3.new(0, 0, 0),
	Density = 0.3,
	Haze = 1,
	Air = Color3.fromRGB(74, 68, 124),
	Decay = Color3.fromRGB(48, 44, 98),
	Tint = Color3.fromRGB(210, 208, 255),
	Saturation = 0,
}

local air = Instance.new("Atmosphere")
local grade = Instance.new("ColorCorrectionEffect")
local box = Instance.new("Sky")

-- `name` is a biome, or a biome and "Night": "SwampNight".
function Sky.set(name: string)
	local biome, night = name:match("^(%u%l+)(%u?%l*)$")
	local light = table.clone(Ambience.Stages[biome :: string]) :: any
	if night == "Night" then
		for field, value in Sky.Night do
			light[field] = value
		end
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
	local pictures = light.Sky
	sky.SkyboxFt, sky.SkyboxBk, sky.SkyboxLf, sky.SkyboxRt =
		pictures.Side, pictures.Side, pictures.Side, pictures.Side
	sky.SkyboxUp, sky.SkyboxDn = pictures.Up, pictures.Down
end

return Sky
