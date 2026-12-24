--!strict
-- OmenLight: the light of the place while a Shadow comes (spec 007, J4): a violet night in the middle of
-- the day. It lies over that of the biome and under the night (AmbienceView.setLayer), so that at night
-- there is nothing to add. What shines by itself, as the bolt and the pillars, stays as bright.
local Ambience = require(script.Parent.Ambience)

local C, RGB = Color3.new, Color3.fromRGB

local OmenLight: Ambience.Ambience = table.freeze({
	ClockTime = 0,
	Brightness = 1.7,
	-- Violet shade, never black: the way, the player and what they carry are made out by it.
	Ambient = C(0.42, 0.34, 0.66),
	OutdoorAmbient = C(0.46, 0.36, 0.76),
	Shift = C(0.02, 0, 0.05),
	Density = 0.34,
	Haze = 2.2,
	Air = RGB(112, 72, 196),
	Decay = RGB(58, 28, 128),
	Tint = RGB(240, 230, 255),
	Saturation = 0,
	Sky = Ambience.Night.Sky,
	Stars = 600,
})

return OmenLight
