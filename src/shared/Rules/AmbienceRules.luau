--!strict
-- AmbienceRules: which light a place of the map has, and what lies between two of them.
local Ambience = require(script.Parent.Parent.Config.Ambience)
local WorldLayout = require(script.Parent.WorldLayout)

type Light = Ambience.Ambience

local AmbienceRules = {}

-- Returns the stage whose strip has the depth `z`, or nil in the base and past the end of the map.
function AmbienceRules.stageAt(z: number): string?
	for _, biome in WorldLayout.biomes() do
		local strip = WorldLayout.biome(biome)
		if -z >= strip.start and -z < strip.start + strip.length then
			return biome
		end
	end
	return nil
end

-- Returns the light that is `share`, from 0 to 1, of the way from `from` to `to`. A picture has nothing in
-- between: the sky changes halfway.
function AmbienceRules.between(from: Light, to: Light, share: number): Light
	return {
		ClockTime = math.lerp(from.ClockTime, to.ClockTime, share),
		Brightness = math.lerp(from.Brightness, to.Brightness, share),
		Ambient = from.Ambient:Lerp(to.Ambient, share),
		OutdoorAmbient = from.OutdoorAmbient:Lerp(to.OutdoorAmbient, share),
		Shift = from.Shift:Lerp(to.Shift, share),
		Density = math.lerp(from.Density, to.Density, share),
		Haze = math.lerp(from.Haze, to.Haze, share),
		Air = from.Air:Lerp(to.Air, share),
		Decay = from.Decay:Lerp(to.Decay, share),
		Tint = from.Tint:Lerp(to.Tint, share),
		Saturation = math.lerp(from.Saturation, to.Saturation, share),
		Sky = if share < 0.5 then from.Sky else to.Sky,
	}
end

return AmbienceRules
