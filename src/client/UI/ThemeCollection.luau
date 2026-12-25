--!strict
-- ThemeCollection: the sizes and the colors of the collection panel. It is a part of Theme, which
-- hands it on as Theme.Collection: a screen requires Theme. Pixels on the reference screen.

local frozen = table.freeze

-- Of a phone, where a pixel here is 0.8 real ones: what a finger presses is 56 or more, and 10 from the
-- next (third criterion of decision D106).
local TOUCH_GAP = 10

-- Where everything goes, from the top left corner of `Content`, which is centered in the window. The
-- page, at `Page`, has the cards at its top.
export type Layout = {
	read Content: Vector2,
	-- The tabs, in rows of `Columns` or in one row when it is nil, `Gap` px apart. `Tab` is the largest
	-- one: those of a row shrink until all of them fit. An icon goes with its middle `Center` px from
	-- the top, over a label `Text` px tall; without labels, `Plate` px at the bottom of the tabs name
	-- the one that shows.
	read Columns: number?,
	read Tab: {
		read Size: Vector2,
		read Icon: number,
		read Center: number,
		read Text: number,
		read Padding: number,
	},
	read TabGap: number,
	read Plate: number?,
	read Page: Vector2,
	read Width: number,
	-- The largest card: with many in a row they are narrower. They go in `Rows` rows.
	read Card: Vector2,
	read Rows: number,
	read CardGap: number,
	-- How far from the top of the page the legend and the footer are.
	read Legend: number,
	read Footer: number,
	read Button: number,
}

-- The tabs in a row over the cards.
local Wide: Layout = frozen({
	Content = Vector2.new(605, 346),
	Columns = nil,
	Tab = frozen({ Size = Vector2.new(145, 60), Icon = 34, Center = 18, Text = 24, Padding = 3 }),
	TabGap = TOUCH_GAP,
	Plate = nil,
	Page = Vector2.new(0, 70),
	Width = 605,
	Card = Vector2.new(140, 170),
	Rows = 1,
	CardGap = 15,
	Legend = 179,
	Footer = 216,
	Button = 220,
})

-- A phone's: the tabs in a column at the left and the cards, which lie down, in two rows, so that
-- everything shows without scrolling. As tall as the window is on the lowest one, with the strip of the gestures of
-- Android.
local Compact: Layout = frozen({
	Content = Vector2.new(708, 272),
	Columns = 1,
	Tab = frozen({ Size = Vector2.new(100, 56), Icon = 28, Center = 15, Text = 23, Padding = 2 }),
	TabGap = TOUCH_GAP,
	Plate = nil,
	Page = Vector2.new(100 + TOUCH_GAP, 0),
	Width = 598,
	Card = Vector2.new(293, 88),
	Rows = 2,
	CardGap = TOUCH_GAP,
	Legend = 187,
	Footer = 214,
	Button = 205,
})

-- A phone's with more tabs than a column holds: two columns of icons, with the name of the one that
-- shows under them.
local Dense: Layout = frozen({
	Content = Vector2.new(708, 272),
	Columns = 2,
	Tab = frozen({ Size = Vector2.new(56, 56), Icon = 40, Center = 25, Text = 0, Padding = 0 }),
	TabGap = TOUCH_GAP,
	Plate = 58,
	Page = Vector2.new(2 * 56 + 2 * TOUCH_GAP, 0),
	Width = 576,
	Card = Vector2.new(282, 88),
	Rows = 2,
	CardGap = TOUCH_GAP,
	Legend = 187,
	Footer = 214,
	Button = 205,
})

return frozen({
	Wide = Wide,
	Compact = Compact,
	Dense = Dense,
	-- The most tabs a column of the phone holds.
	ColumnTabs = 4,
	-- What a button takes over and under the label of a tab without an icon.
	TabRoom = 16,
	-- Seconds before the panel says that loading takes long, and between two looks for a creature
	-- whose meshes were late.
	SlowSeconds = 10,
	LookSeconds = 0.25,
	-- How small the cards start when a tab opens.
	PageScale = 0.9,
	-- One card: the plate at its bottom with the name, `Name` px tall, over the gems of the mutations,
	-- `Gem` px each; the coins in a pill at its top, `Rate` px tall and `RateLetter` px wide per letter.
	-- A card under `Narrow` px has its name `NameSpill` px over each side of the plate: it could not be
	-- read on a phone otherwise.
	Card = frozen({
		Corner = 10,
		Stroke = 3,
		Inset = 4,
		Name = 40,
		NameSpill = 3,
		Narrow = 100,
		-- One more than `Ratio` times as wide as it is tall has the beast at the left of its words, which
		-- take `Words` px or more, with the name `Name` px tall.
		Beside = frozen({ Ratio = 1.4, Words = 116, Name = 34 }),
		Gems = 26,
		Gem = 22,
		GemGap = 7,
		Rate = 22,
		RateIcon = 20,
		RateStart = 1,
		RateGap = 3,
		RateLetter = 9.5,
		RateEnd = 1,
		RateFade = 0.35,
		PlateFade = 0.45,
		TextureFade = 0.25,
		Rays = 1.9,
		RaysFade = 0.25,
		Unknown = 30,
	}),
	-- A species the player never had: the ground its shadow shows on, and the dashes of its border.
	Missing = frozen({
		Ground = ColorSequence.new(Color3.fromRGB(116, 138, 166), Color3.fromRGB(52, 64, 86)),
		Shadow = Color3.new(0, 0, 0),
		Dash = Vector2.new(10, 3),
		DashGap = 7,
		DashInset = 4,
		DashFade = 0.25,
	}),
	-- A card before the server says what it holds.
	Waiting = frozen({
		Ground = ColorSequence.new(Color3.fromRGB(150, 158, 172), Color3.fromRGB(84, 92, 108)),
		RaysFade = 0.6,
	}),
	-- How a drawing is seen: from its front and a side, a bit from above, its head away from the pill
	-- of the coins. `Back` is its dark copy behind it. The hop is how it answers a tap.
	Drawing = frozen({
		From = Vector3.new(0.75, 0.45, -1),
		FieldOfView = 30,
		-- How little the width over the height may change without aiming the camera again.
		SameShape = 0.005,
		Ambient = Color3.fromRGB(165, 165, 178),
		Light = Color3.fromRGB(190, 185, 170),
		LightDirection = Vector3.new(-0.6, -1, 0.8),
		BackScale = 1.1,
		BackDrop = 3,
		BackFade = 0.35,
		HopRise = 22,
		HopTurn = -7,
		Hop = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
	}),
	-- A gem, as shares of its side.
	Gem = frozen({
		Tilt = 45,
		Stone = 0.62,
		Corner = 0.16,
		Stroke = 2,
		Tint = 0.55,
		Shine = 0.22,
		ShineCorner = 1,
		Glint = 1.7,
		GlintFade = 0.15,
		Lock = 0.7,
		HoleFade = 0.25,
		HoleStroke = 1,
	}),
	Legend = frozen({ Height = 24, Gem = 24, Gap = 4 }),
	-- The words over the bar at the left of the footer, and the button at its right.
	Footer = frozen({ Height = 58, Caption = 24, Bar = 30, Gap = 8, Check = 44 }),
	-- The coins a new species or mutation left, over the feet of its beast: as wide as the card lets it
	-- be, up to `Width`, with a coin of `Icon` px that goes `Over` px out at its left.
	Find = frozen({ Width = 112, Height = 34, Icon = 30, Over = 5, Gap = 2, Low = 2, Corner = 3 }),
	-- The sparks of a reward: how many, how far they fly, half of them only `Near` as far, and how large
	-- they start and end.
	Burst = frozen({
		Count = 16,
		Reach = Vector2.new(170, 90),
		Near = 0.6,
		Size = 16,
		EndSize = 4,
		Corner = 2,
		Tilt = 45,
		Turn = 270,
		Time = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	}),
})
