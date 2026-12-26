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
		Now = 0.28,
		Arrow = 52,
		ArrowIcon = 54,
		NowFace = even(0x7C93B4, 0x3E5274, 0x24324E),
		NextFace = even(0xFFE05A, 0xFFA61E, 0xE0640A),
		Title = 32,
		Pill = 32,
		-- What comes with the next one, on pills one over the other at its left, and where its drawing
		-- starts, which they leave free.
		Gain = 146,
		Aside = 0.32,
		Rays = 1.3,
		RaysFade = 0.35,
		Strip = 46,
		-- The share of the width of the strip of what goes, its headings and the icon of each thing.
		Lose = 0.58,
		LoseHeading = 44,
		KeepHeading = 50,
		Item = 28,
		Bottom = 64,
		Bar = 29,
		BarIcon = 30,
		Button = Vector2.new(236, 60),
		Waiting = frozen({ Count = 2, Size = Vector2.new(290, 190) }),
		-- Where the treadmill is seen from: behind the runner, whom its beast looks at.
		From = Vector3.new(-0.75, 0.55, 1),
		Belt = Color3.fromRGB(45, 48, 58),
		-- The engine puts up a mesh a moment after its part: a model settles under the icon meanwhile.
		SettleSeconds = 1,
		-- The icon of a treadmill without a model, as a share of the height of its card, and its px.
		Icon = 0.62,
		IconSize = 90,
	}),
	-- The card of a beast, of the pen or of the one that arrives at a full one, from the top: its species
	-- and its mutation, the beast itself and, over the button that sells it, what it makes.
	Beast = frozen({
		Width = 190,
		Padding = 8,
		Title = 30,
		Rate = 32,
		RateWidth = 124,
		Button = 54,
		Gem = 34,
		-- Where the beast is seen from: its front, a bit over it.
		From = Vector3.new(0.8, 0.5, -1),
		-- Of a card out of sight nothing is drawn, but of those up to `Ahead` px away.
		Ahead = 200,
		-- The place that the next level of the Pen upgrade opens, and its padlock.
		Locked = even(0x56688A, 0x33425F, 0x1E2942),
		Lock = 84,
		-- How much of its accent the name of a mutation keeps, over white.
		Tint = 0.45,
		Waiting = frozen({ Count = 3, Size = Vector2.new(190, 210) }),
		-- The Dream Bed: its button on half a row, `Gap` px from the other one, and the pill of the one that
		-- sleeps, with how long is left under a title.
		Dream = frozen({
			-- Not the green of the sale under it.
			Theme = "purple",
			Gap = 6,
			Tile = frozen({
				Size = Vector2.new(84, 54),
				Icon = 28,
				Center = 16,
				Text = 19,
				Padding = 3,
			}),
			Night = even(0x5B4BC4, 0x3C2F96, 0x261C66),
			Icon = 46,
			Title = 20,
			Clock = 26,
		}),
	}),
	-- The biomes: the one the player looks at, large, over the path of all of them. `Picture` is the share
	-- of its width its view takes; its words and its button go beside it.
	Biome = frozen({
		Padding = 10,
		Gap = 8,
		Inner = 9,
		Picture = 0.37,
		Title = 40,
		TitleText = 34,
		Lines = 34,
		Bar = 28,
		Button = 52,
		Badge = 56,
		Tile = 76,
		TileBadge = 32,
		TileName = 26,
		Shade = 0.45,
		NameFade = 0.35,
		Waiting = frozen({ Count = 2, Size = Vector2.new(290, 190) }),
	}),
	-- How full the pen is, on a pill in the header, `Right` px from its edge: at the left of the X.
	Count = frozen({ Size = Vector2.new(124, 46), Right = 82, Icon = 40 }),
	-- The sentence over the cards of a full pen.
	Message = 34,
	-- A model on a card, as its camera sees it, turning `Sway` degrees to
	-- each side in `SwaySeconds`. `Fill` is how much of the view it takes.
	Drawing = frozen({
		FieldOfView = 26,
		Fill = 0.94,
		Sway = 16,
		SwaySeconds = 6,
		Ambient = Color3.fromRGB(170, 170, 182),
		Light = Color3.fromRGB(200, 195, 180),
		LightDirection = Vector3.new(-0.6, -1, 0.8),
	}),
	Moves = frozen({
		-- The cards of a window come in one after another, `EnterStep` seconds apart, from `EnterScale`;
		-- after `EnterMost` of them, all at once.
		EnterMost = 4,
		EnterSeconds = 0.22,
		EnterStep = 0.035,
		EnterScale = 0.7,
		-- What says no: a piece that goes `ShakeBy` px to each side. Turned, what it clips would spill.
		Shake = TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 2, true),
		ShakeBy = 7,
	}),
})
