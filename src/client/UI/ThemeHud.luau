--!strict
-- ThemeHud: where the pieces of the HUD go and how big they are: the buttons, the counters, the cart and
-- what a phone folds. It is a part of Theme, which hands it on: a screen requires Theme. Pixels on the
-- reference screen.

local frozen = table.freeze

-- The buttons that always show: the shop and the index, whole, and the menu, an icon alone, in a column
-- at the left edge under Roblox's top bar; on a phone, smaller tiles in a row at the top, over the reach
-- of the thumb.
local Buttons = frozen({
	Margin = 16,
	Gap = 8,
	-- What stays free between them and the top center.
	Clear = 6,
	Size = Vector2.new(148, 54),
	Menu = frozen({ Size = Vector2.new(56, 56), Icon = 40, Center = 25, Text = 0, Padding = 0 }),
	Tile = frozen({ Size = Vector2.new(72, 64), Icon = 40, Center = 22, Text = 20, Padding = 4 }),
})

-- The coins and the Speed: an icon and a number with an outline, without a panel. `Top` px from the top,
-- under the buttons; on a phone, in the top right corner. One every `Step` px.
local Counter = frozen({
	Size = Vector2.new(176, 34),
	Step = 38,
	Margin = 16,
	Top = 206,
	Icon = 38,
	Tilt = -8,
	Gap = 6,
	Stroke = 3,
	Coins = ColorSequence.new(Color3.fromHex("FFF27A"), Color3.fromHex("FFB300")),
	Speed = ColorSequence.new(Color3.fromHex("C4F4FF"), Color3.fromHex("4FB4FD")),
	CoinTint = Color3.fromHex("FFD23F"),
	SpeedTint = Color3.fromHex("8FE3FC"),
})

-- The HUD of a layer lower than `Height`, which is a phone's. Sprint goes at the left of Roblox's jump
-- button and Calm, with a bar of `Bar` px, up and left of it, beside Capture: each `Right` and `Bottom`
-- px off its corner of the layer. The key of Sprint sticks `KeyDip` px into its tile, from over it. The
-- bottom center stays free for the banner of the Legendary (UI/Hud/Announcement, 440 x 88 px); the Train
-- button goes right over it, `Prompt.Left` px left of the center to clear Calm.
-- Capture sits `CaptureBottom` px off the edge, over the jump button and Sprint whatever the input.
-- The icon of the Sleep bars in two columns is `PairIcon` px, so three rows and the cage end over Calm.
local Compact = frozen({
	Height = 560,
	Sprint = frozen({ Size = Vector2.new(57, 72), Right = 122, Bottom = 24, KeyDip = 7 }),
	Calm = frozen({ Size = Vector2.new(80, 72), Right = 267, Bottom = 118 }),
	Gap = 4,
	Bar = 18,
	PairIcon = 30,
	CaptureBottom = 121,
	Prompt = frozen({ Left = 46, Bottom = 114 }),
	-- The tile of the cart or of a barrier, under those of the buttons.
	Cart = Vector2.new(80, 72),
})

-- The cart HUD: the bar of the cage, `Gap` px under the last row of the Sleep bars, turns to danger
-- under `Danger` of its life. The button that takes the cart out goes under the counters, up to `Button`
-- px, `ButtonTop` px from the top, over the thumb that rests on a tablet's thumbstick, from `Near` studs
-- around the parked cart. The barrier hint shows from `HintDistance` studs away, as a button of `Hint` px;
-- on a phone it takes the place of the cart button.
local Cart = frozen({
	CageBar = Vector2.new(240, 30),
	Gap = 6,
	Danger = 0.3,
	Button = Vector2.new(220, 60),
	ButtonTop = 292,
	Near = 3,
	HintDistance = 30,
	Hint = Vector2.new(300, 72),
})

-- The room of Roblox's chat window, `Clear` px from what is beside it (UI/Hud/ChatRoom). At the bottom
-- it ends before the banner of the Legendary with its halo, `BottomCenter` px wide, and under the
-- column of buttons, which ends `ButtonsBottom` px from the top, or `TilesBottom` where it folds to
-- tiles. What is at the left edge slides out by `Slide` of the width of the layer. A chat that opens
-- within `OpensWithin` seconds of the start, and within `Settle` of the first time the game closed it,
-- was opened by Roblox.
local Chat = frozen({
	Clear = 6,
	BottomCenter = 458,
	ButtonsBottom = 360,
	TilesBottom = 168,
	Slide = 0.5,
	Settle = 3,
	OpensWithin = 10,
})

return frozen({
	Buttons = Buttons,
	Counter = Counter,
	Compact = Compact,
	Cart = Cart,
	Chat = Chat,
})
