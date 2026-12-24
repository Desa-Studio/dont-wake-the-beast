--!strict
-- Wet: the weathers of water: the shower of Meadow and the downpour of Swamp (spec 007, W1).
local Kit = require(script.Parent.Kit)

local RGB, C = Color3.fromRGB, Color3.new
local TOP, BOTTOM = Enum.NormalId.Top, Enum.NormalId.Bottom
local SQUARE = Kit.SQUARE
local STILL = NumberRange.new(0)
local fade, through, over = Kit.fade, Kit.through, Kit.over

-- Rain in the sun: few drops, thick and bright.
local SHOWER = Kit.look(
	over("Meadow", {
		Brightness = 3,
		Shift = C(0.12, 0.08, 0.02),
		Haze = 1.7,
		Air = RGB(214, 228, 240),
		Tint = RGB(255, 251, 238),
		Saturation = 0.1,
	}),
	{
		{
			Name = "Drops",
			Where = "Around",
			Texture = SQUARE,
			Rate = 100,
			Lifetime = NumberRange.new(0.5, 0.6),
			Color = fade(RGB(236, 248, 255), RGB(150, 206, 255)),
			Size = NumberSequence.new(0.7),
			Stretch = -2.2,
			Transparency = through(0.35),
			Box = Vector3.new(70, 1, 70),
			Height = 18,
			Face = BOTTOM,
			Tilt = 6,
			Speed = NumberRange.new(62, 72),
			Spread = 1,
			Pull = Vector3.zero,
			Spin = STILL,
			Glow = 0.3,
			ShowsInLow = true,
		},
		{
			Name = "Splashes",
			Where = "Ground",
			Texture = SQUARE,
			Rate = 70,
			Lifetime = NumberRange.new(0.25, 0.35),
			Color = fade(RGB(255, 255, 255), RGB(170, 214, 255)),
			Size = NumberSequence.new(0.34, 0),
			Stretch = 0,
			Transparency = NumberSequence.new(0.2),
			Box = Vector3.new(60, 0.2, 60),
			Height = 0,
			Face = TOP,
			Tilt = 0,
			Speed = NumberRange.new(5, 9),
			Spread = 40,
			Pull = Vector3.new(0, -40, 0),
			Spin = STILL,
			Glow = 0.2,
			ShowsInLow = false,
		},
	}
)

-- A grey downpour with wind.
local RAIN = Kit.look(
	over("Swamp", {
		Brightness = 1.5,
		Ambient = C(0.34, 0.4, 0.42),
		OutdoorAmbient = C(0.38, 0.45, 0.47),
		Shift = C(0, 0.01, 0.02),
		Haze = 2.4,
		Air = RGB(146, 172, 172),
		Decay = RGB(116, 144, 148),
		Tint = RGB(234, 246, 250),
		Saturation = -0.04,
	}),
	{
		{
			Name = "Drops",
			Where = "Around",
			Texture = SQUARE,
			Rate = 100,
			Lifetime = NumberRange.new(0.38, 0.46),
			Color = fade(RGB(224, 240, 246), RGB(150, 190, 206)),
			Size = NumberSequence.new(0.7),
			Stretch = -2.6,
			Transparency = through(0.4),
			Box = Vector3.new(56, 1, 56),
			Height = 18,
			Face = BOTTOM,
			Tilt = 12,
			Speed = NumberRange.new(84, 96),
			Spread = 1,
			Pull = Vector3.zero,
			Spin = STILL,
			Glow = 0.1,
			ShowsInLow = true,
		},
		{
			Name = "Curtain",
			Where = "Around",
			Texture = SQUARE,
			Rate = 90,
			Lifetime = NumberRange.new(0.38, 0.46),
			Color = fade(RGB(206, 226, 234), RGB(140, 176, 192)),
			Size = NumberSequence.new(0.9),
			Stretch = -2.8,
			Transparency = through(0.6),
			Box = Vector3.new(120, 1, 120),
			Height = 18,
			Face = BOTTOM,
			Tilt = 12,
			Speed = NumberRange.new(84, 96),
			Spread = 1,
			Pull = Vector3.zero,
			Spin = STILL,
			Glow = 0.1,
			ShowsInLow = false,
		},
		{
			Name = "Splashes",
			Where = "Ground",
			Texture = SQUARE,
			Rate = 90,
			Lifetime = NumberRange.new(0.25, 0.35),
			Color = fade(RGB(236, 248, 252), RGB(160, 200, 214)),
			Size = NumberSequence.new(0.34, 0),
			Stretch = 0,
			Transparency = NumberSequence.new(0.25),
			Box = Vector3.new(60, 0.2, 60),
			Height = 0,
			Face = TOP,
			Tilt = 0,
			Speed = NumberRange.new(5, 9),
			Spread = 40,
			Pull = Vector3.new(0, -40, 0),
			Spin = STILL,
			Glow = 0,
			ShowsInLow = false,
		},
	}
)

return table.freeze({ Shower = SHOWER, Rain = RAIN })
