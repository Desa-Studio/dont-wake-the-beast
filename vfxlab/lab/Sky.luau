--!strict
-- Sky: the light of each biome as the game has it (Config/Ambience), and its night.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)

type Light = Ambience.Ambience

local Sky = {}

-- A night to compare with the one of the game (Config/Ambience.Night): the same, with these fields instead.
Sky.Proposal = {
	Brightness = 2.6,
	Ambient = Color3.new(0.52, 0.52, 0.78),
	OutdoorAmbient = Color3.new(0.58, 0.6, 0.92),
	Density = 0.3,
	Haze = 2,
	Air = Color3.fromRGB(150, 130, 235),
	Tint = Color3.fromRGB(236, 232, 255),
}

local air = Instance.new("Atmosphere")
local grade = Instance.new("ColorCorrectionEffect")
local box = Instance.new("Sky")

-- The light called `name`, before the changes of `Proposal`.
local function lightOf(name: string): any
	return Ambience.Stages[name]
		or if name == "Proposal" then Ambience.Night else (Ambience :: any)[name]
end

-- Whether there is a light called `name`: a biome, `"Night"` or `"GoldenNight"` as the game has them, or
-- `"Proposal"`.
function Sky.has(name: string): boolean
	local light = lightOf(name)
	return type(light) == "table" and light.ClockTime ~= nil
end

function Sky.set(name: string)
	local base = lightOf(name)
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
