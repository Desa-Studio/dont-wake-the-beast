--!strict
-- Wet: the weathers of water: the shower of Meadow and the downpour of Swamp (spec 007, W1).
local Kit = require(script.Parent.Kit)

local RGB, C = Color3.fromRGB, Color3.new
local TOP, BOTTOM = Enum.NormalId.Top, Enum.NormalId.Bottom
local SQUARE, RING = Kit.SQUARE, Kit.RING
local STILL = NumberRange.new(0)
local fade, over = Kit.fade, Kit.over

-- Rain in the sun: few drops, thick and bright.
local SHOWER = Kit.look(
	over("Meadow", {
		Brightness = 3,
		-- Its own shade, greyer than that of the day.
		Ambient = C(0.4, 0.42, 0.44),
		OutdoorAmbient = C(0.46, 0.49, 0.52),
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
			Copies = 2,
			Lifetime = NumberRange.new(0.26, 0.32),
			Color = fade(RGB(236, 248, 255), RGB(150, 206, 255)),
			Size = NumberSequence.new(0.7),
			Stretch = -2.4,
			IsFlat = false,
			Transparency = NumberSequence.new(0.3),
			Box = Vector3.new(34, 1, 26),
			Height = 9,
			Face = BOTTOM,
			Tilt = 6,
			Speed = NumberRange.new(60, 70),
			Spread = 1,
			Pull = Vector3.zero,
			Spin = STILL,
			Glow = 0.3,
			ShowsInLow = true,
		},
		{
			Name = "Splashes",
			Where = "Ground",
			Texture = RING,
			Rate = 60,
			Copies = 1,
			Lifetime = NumberRange.new(0.28, 0.34),
			Color = fade(RGB(240, 250, 255), RGB(190, 226, 255)),
			Size = NumberSequence.new(0.8, 3.2),
			Stretch = 0,
			IsFlat = true,
			Transparency = NumberSequence.new(0, 1),
			Box = Vector3.new(30, 0.2, 26),
			Height = 0,
			Face = TOP,
			Tilt = 0,
			Speed = NumberRange.new(0.01),
			Spread = 0,
			Pull = Vector3.zero,
			Spin = STILL,
			Glow = 0.3,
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
			Copies = 4,
			Lifetime = NumberRange.new(0.2, 0.24),
			Color = fade(RGB(224, 240, 250), RGB(170, 204, 220)),
			Size = NumberSequence.new(0.75),
			Stretch = -2.8,
			IsFlat = false,
			Transparency = NumberSequence.new(0.35),
			Box = Vector3.new(34, 1, 26),
			Height = 9,
			Face = BOTTOM,
			Tilt = 12,
			Speed = NumberRange.new(84, 96),
			Spread = 1,
			Pull = Vector3.zero,
			Spin = STILL,
			Glow = 0.2,
			ShowsInLow = true,
		},
		{
			Name = "Splashes",
			Where = "Ground",
			Texture = RING,
			Rate = 70,
			Copies = 1,
			Lifetime = NumberRange.new(0.28, 0.34),
			Color = fade(RGB(235, 248, 255), RGB(180, 214, 226)),
			Size = NumberSequence.new(0.8, 3.2),
			Stretch = 0,
			IsFlat = true,
			Transparency = NumberSequence.new(0, 1),
			Box = Vector3.new(30, 0.2, 26),
			Height = 0,
			Face = TOP,
			Tilt = 0,
			Speed = NumberRange.new(0.01),
			Spread = 0,
			Pull = Vector3.zero,
			Spin = STILL,
			Glow = 0.3,
			ShowsInLow = false,
		},
	}
)

return table.freeze({ Shower = SHOWER, Rain = RAIN })
