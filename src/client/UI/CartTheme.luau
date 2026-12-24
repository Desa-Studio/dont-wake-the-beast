--!strict
-- CartTheme: the sizes, colors and distances of the cart HUD, the barrier hint and the biomes panel
-- (R001-T064), and how the HUD folds on a phone. It is a part of Theme, which hands it on: a screen
-- requires Theme. Pixels on the reference screen.
local ThemeBiomes = require(script.Parent.ThemeBiomes)

local frozen = table.freeze

-- A gradient of two colors (0xRRGGBB), top to bottom.
local function scene(top: number, bottom: number): ColorSequence
	return ColorSequence.new(
		Color3.fromHex(string.format("%06X", top)),
		Color3.fromHex(string.format("%06X", bottom))
	)
end

-- The sky and the ground behind the icon of each biome in its card.
local SCENES: { [string]: ColorSequence } = {
	Meadow = scene(0xB2FF58, 0x34B012),
	Swamp = scene(0x62E0B0, 0x17614C),
	Canyon = scene(0xFFC45C, 0xD84E1C),
	Frost = scene(0xC4F4FF, 0x3A8CE0),
	Volcano = scene(0xFF6238, 0x561A34),
}
frozen(SCENES)

-- The HUD of a layer lower than `Height`, which is a phone's: the buttons that open the panels and
-- those of the trip shrink to tiles. Sprint goes at the left of Roblox's jump button and Calm, with a
-- bar of `Bar` px, up and left of it, beside Capture: each `Right` and `Bottom` px off its corner of
-- the layer. The key of Sprint sticks `KeyDip` px into its tile, from over it. The bottom center stays free for the banner of the Legendary (UI/Hud/Announcement,
-- 440 x 88 px); the Train button goes right over it, `Prompt.Left` px left of the center to clear
-- Calm. The cart button and the hint of a barrier are tiles `CartRow` rows under that of the shop,
-- away from the thumb that rests on the thumbstick.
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
	CartRow = 1,
})

-- The cart HUD: the bar of the cage, `Gap` px under the last row of the Sleep bars, turns to danger
-- under `Danger` of its life. The buttons go `ButtonsRow` rows under that of the shop, up to `Button`
-- px: the row between is of the settings button, and lower they would be under the thumb on a tablet.
-- The barrier hint shows from `HintDistance` studs away, as a button of `Hint` px; on a phone it
-- takes the place of the cart button.
local Cart = frozen({
	CageBar = Vector2.new(240, 30),
	Gap = 6,
	Danger = 0.3,
	Button = Vector2.new(240, 65),
	ButtonsRow = 2,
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
	ButtonsBottom = 391,
	TilesBottom = 180,
	Slide = 0.5,
	Settle = 3,
	OpensWithin = 10,
})

-- One card of the biomes panel: the picture at its left, the words after it and the button at its
-- right. `Lines` is the height of the two lines of the obstacles.
local Biomes = frozen({
	Height = 116,
	Picture = 92,
	Icon = 66,
	Badge = 36,
	Rays = 1.6,
	RaysFade = 0.55,
	Shade = 0.68,
	Lines = 34,
	Bar = 28,
	Button = Vector2.new(176, 56),
	Scenes = SCENES,
	Portraits = ThemeBiomes.Portraits,
})

-- Roblox's own list of players (decision D140), at the top right corner. It starts open on a PC and on a
-- big tablet, and no script can tell: the counters go under it. `Bottom` is how far down it gets, in real px,
-- with the 8 players of a full server; what goes at that side under the counters, up from the bottom
-- edge, is `Under` px high.
local PlayerList = frozen({ Bottom = 212, Under = 280 })

return frozen({
	Compact = Compact,
	Cart = Cart,
	Chat = Chat,
	Biomes = Biomes,
	PlayerList = PlayerList,
})
