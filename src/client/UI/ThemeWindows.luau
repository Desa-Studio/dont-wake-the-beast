--!strict
-- ThemeWindows: the sizes, colors and moves of the windows of the upgrades, the rebirth, the pen and the
-- biomes (spec 005): few cards, large, in colors of their own. Pixels on the reference screen; a number
-- below 1 is a share of the piece or a transparency.

local frozen = table.freeze

-- A gradient of colors (0xRRGGBB), top to bottom, evenly spread.
local function even(...: number): ColorSequence
	local colors, points = { ... }, {}
	for index, color in colors do
		local at = (index - 1) / (#colors - 1)
		local value = Color3.fromHex(string.format("%06X", color))
		table.insert(points, ColorSequenceKeypoint.new(at, value))
	end
	return ColorSequence.new(points)
end

-- The face of the card of each upgrade.
local UPGRADE_FACES: { [string]: ColorSequence } = {
	Pen = even(0x8CEB4A, 0x3CB01E, 0x1E7A1C),
	Feeder = even(0xFFD84A, 0xFF9E1C, 0xD8660A),
	CalmKit = even(0xC98CFF, 0x8A46F0, 0x5420B8),
	SoftGrip = even(0xFF9AC8, 0xF2508E, 0xB01E60),
	Cage = even(0xFFA070, 0xEE5A2E, 0xA82A18),
	Suspension = even(0x7CD6FF, 0x2F92F2, 0x1A56BE),
}
frozen(UPGRADE_FACES)

return frozen({
	-- A row of cards that goes on to the right: the space around them, between them and for its bar.
	Shelf = frozen({ Inset = 10, Gap = 10, Bar = 8 }),
	-- The words over a card go on a dark pill.
	Pill = frozen({ Fade = 0.42, Corner = 7 }),
	-- The card of an upgrade, `Width` px: three fit in a window and the fourth shows its edge. From the
	-- top: its name, a pip per level, its icon and, over the button, what it gives.
	Upgrade = frozen({
		Width = 190,
		Padding = 8,
		Title = 32,
		Pip = Vector2.new(22, 10),
		PipGap = 5,
		PipCorner = 3,
		Button = 54,
		Pill = 56,
		Icon = 100,
		IconMax = 150,
		Rays = 1.7,
		RaysFade = 0.62,
		Shade = 0.42,
		Lock = 48,
		Waiting = frozen({ Count = 3, Size = Vector2.new(190, 210) }),
		Faces = UPGRADE_FACES,
		PipOn = even(0xFFF3A0, 0xFFC21A),
		PipOff = Color3.fromRGB(12, 20, 36),
		PipFade = 0.45,
	}),
	-- The rebirth, top to bottom: the treadmill the player has and, larger, the one they get, which take
	-- what is left; a strip with what goes and what stays; and the two bars beside the button.
	Rebirth = frozen({
		Padding = 10,
		Gap = 8,
		-- The share of the width of the treadmill of now, and the room of the arrow after it.
		Now = 0.36,
		Arrow = 52,
		ArrowIcon = 54,
		NowFace = even(0x7C93B4, 0x3E5274, 0x24324E),
		NextFace = even(0xFFE05A, 0xFFA61E, 0xE0640A),
		Title = 32,
		Pill = 32,
		-- What the next one trains and the cart that comes with it, on the pills at its foot.
		Faster = 184,
		Cart = 122,
		Rays = 1.3,
		RaysFade = 0.35,
		Strip = 46,
		-- The share of the width of the strip of what goes, its heading and the icon of each thing.
		Lose = 0.61,
		Heading = 96,
		Item = 28,
		Bottom = 64,
		Bar = 29,
		BarIcon = 30,
		Button = Vector2.new(236, 60),
		Waiting = frozen({ Count = 2, Size = Vector2.new(290, 190) }),
		Belt = Color3.fromRGB(45, 48, 58),
		-- The icon of a treadmill without a model, as a share of the height of its card, and its px.
		Icon = 0.62,
		IconSize = 90,
	}),
	-- A model on a card, as its camera sees it: from its front, a bit over it, turning `Sway` degrees to
	-- each side in `SwaySeconds`. `Fill` is how much of the view it takes.
	Drawing = frozen({
		From = Vector3.new(0.8, 0.5, -1),
		FieldOfView = 26,
		Fill = 0.94,
		Sway = 16,
		SwaySeconds = 6,
		Ambient = Color3.fromRGB(170, 170, 182),
		Light = Color3.fromRGB(200, 195, 180),
		LightDirection = Vector3.new(-0.6, -1, 0.8),
	}),
	Moves = frozen({
		-- The cards of a window come in one after another, `EnterStep` seconds apart, from `EnterScale`.
		EnterSeconds = 0.22,
		EnterStep = 0.035,
		EnterScale = 0.7,
		-- What says no: a card that turns `ShakeTurn` degrees to each side.
		Shake = TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 2, true),
		ShakeTurn = 2.5,
	}),
})
