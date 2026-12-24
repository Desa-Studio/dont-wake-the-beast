--!strict
-- AmbienceRules: which light a place of the map has, and what lies between two of them.
local Ambience = require(script.Parent.Parent.Config.Ambience)
local WorldLayout = require(script.Parent.WorldLayout)

type Light = Ambience.Ambience

local STAGES = WorldLayout.stages()
-- From the plaza to the end of the map, in studs. The views ask in every frame.
local LENGTH = STAGES.size.z / 2 - STAGES.center.z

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

-- What does not go little by little: the hour of the sun, the pictures and the stars.
type Top = { read ClockTime: number, read Sky: Ambience.Skybox, read Stars: number? }

-- The light that is `share` of the way from `from` to `to`, under the hour and the sky of `top`.
local function mix(from: Light, to: Light, share: number, top: Top): Light
	return {
		ClockTime = top.ClockTime,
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
		Sky = top.Sky,
		Stars = top.Stars,
		KeepsSky = from.KeepsSky and to.KeepsSky,
	}
end

-- Returns the light that is `share`, from 0 to 1, of the way from `from` to `to`. A picture has nothing in
-- between: the sky changes halfway.
function AmbienceRules.between(from: Light, to: Light, share: number): Light
	local nearest = if share < 0.5 then from else to
	return mix(from, to, share, {
		ClockTime = math.lerp(from.ClockTime, to.ClockTime, share),
		Sky = nearest.Sky,
		Stars = nearest.Stars,
	})
end

-- Returns `light` with `share`, from 0 to 1, of `look` laid over it. The hour is the only number that
-- jumps, with the sky, halfway: one that ran would swing every shadow of the map. A look that KeepsSky
-- leaves both as they are under it.
function AmbienceRules.under(light: Light, look: Light, share: number): Light
	if share <= 0 then
		return light
	end
	return mix(light, look, share, if share < 0.5 or look.KeepsSky then light else look)
end

-- Returns how far along the map the depth `z` is: from 0, at the plaza and behind it, to 1 at its end.
function AmbienceRules.along(z: number): number
	return math.clamp(-z / LENGTH, 0, 1)
end

return AmbienceRules
