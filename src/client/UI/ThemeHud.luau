--!strict
-- ThemeHud: where the pieces of the HUD go and how big they are: the buttons, the counters, the cart and
-- what a phone folds. It is a part of Theme, which hands it on: a screen requires Theme. Pixels on the
-- reference screen.

local ThemeBubble = require(script.Parent.ThemeBubble)
local ThemePajamas = require(script.Parent.ThemePajamas)

local frozen = table.freeze

-- The buttons that always show: the shop, the index and the menu, whole, in a column at the left edge under
-- Roblox's top bar; on a phone, smaller tiles in a row at the top, over the reach of the thumb, that of the
-- menu the narrowest.
local Buttons = frozen({
	Margin = 16,
	Gap = 8,
	-- What stays free between them and the top center.
	Clear = 6,
	Size = Vector2.new(148, 54),
	Menu = frozen({ Size = Vector2.new(60, 64), Icon = 38, Center = 22, Text = 20, Padding = 2 }),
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
	-- What sets them apart from a sign behind: dark from the icon to the end of a number, then nothing.
	ShadeCorner = 12,
	Shade = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.6, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	}),
})

-- The bar of the next rebirth, right under the Speed: `Size` px with its icon, which sticks out of it.
local Meter = frozen({ Size = Vector2.new(176, 24), Icon = 30, Gap = 4 })

-- What to do next, once the tutorial is over, where the tutorial spoke: a button of `Button` px with the bar
-- of how far the player is, `Bar` px tall and `Share` of its width, over its lower edge. On a phone out in a
-- biome it folds to a tile, `NewSeconds` after it came.
local Goal = frozen({
	Size = Vector2.new(340, 74),
	Button = 56,
	Bar = 24,
	Share = 0.62,
	NewSeconds = 5,
})

-- The HUD of a layer lower than `Height`, which is a phone's. Sprint goes at the left of Roblox's jump
-- button and Calm, with a bar of `Bar` px, up and left of it, beside Capture: each `Right` and `Bottom`
-- px off its corner of the layer. The key of Sprint sticks `KeyDip` px into its tile, from over it. The
-- Train and Stop button goes at the bottom center, `PromptBottom` px off the edge, under the character.
-- Capture sits `CaptureBottom` px off the edge, over the jump button and Sprint whatever the input.
-- The icon of the Sleep bars in two columns, and in the row that folds, is `PairIcon` px.
local Compact = frozen({
	Height = 560,
	Sprint = frozen({ Size = Vector2.new(57, 72), Right = 122, Bottom = 24, KeyDip = 7 }),
	Calm = frozen({ Size = Vector2.new(80, 72), Right = 267, Bottom = 118 }),
	Gap = 4,
	Bar = 18,
	PairFrom = 2,
	-- From so many beasts on, their Sleep bars fold in one row as wide as this, with at most so many whole.
	FoldFrom = 3,
	FoldWidth = 324,
	FoldWhole = 2,
	PairIcon = 30,
	-- Capture right over the jump button, as low as a finger allows: over it goes the clock of the night.
	CaptureBottom = 121,
	CaptureTall = 55,
	PromptBottom = 12,
	-- The Energy Drink beside Stop, `Right` px off the edge, clear of the jump button, with its caption over
	-- the last `Caption` px: before them is the card of what the player trains for. Away from the treadmill,
	-- the time it has left goes at the left of the bar of the rebirth, `Away` px off the edge,
	-- with a picture of `Icon` px, and `Drop` px lower than it: off the line of the offer to invite, which ends there.
	Drink = frozen({ Right = 128, Caption = 118, Away = 200, Time = 52, Icon = 24, Drop = 5 }),
	-- The tile of a barrier, under those of the buttons.
	Cart = Vector2.new(80, 72),
})

-- The cart HUD: the bar of the cage, `Gap` px under the last row of the Sleep bars, turns to danger
-- under `Danger` of its life or `DangerSeconds` before what hits it breaks it, whichever comes first: a Calm takes
-- two, and strong beasts take the last third in one. The button that takes the cart out goes under the counters and the bar of the rebirth, up to `Button`
-- px, `ButtonTop` px from the top, over the thumb that rests on a tablet's thumbstick, from `Near` studs
-- around the parked cart; that of the repair takes no press before `Settle` seconds. The barrier hint shows from `HintDistance` studs away, as a button of `Hint` px;
-- on a phone it goes under the buttons.
local Cart = frozen({
	CageBar = Vector2.new(240, 30),
	Gap = 6,
	Danger = 0.3,
	DangerSeconds = 4,
	Button = Vector2.new(220, 60),
	ButtonTop = 314,
	Near = 3,
	Settle = 0.4,
	HintDistance = 30,
	Hint = Vector2.new(300, 72),
	-- On a phone: wider than the tile of the cart, for "4,550/40K" to have room at its sides, and lower, to stay
	-- over the resting thumb of the smallest one while it pulses.
	HintTile = Vector2.new(116, 60),
})

-- The room of Roblox's chat window, `Clear` px from what is beside it (UI/Hud/ChatRoom). At the bottom
-- it ends before the character and the Train button, `BottomCenter` px wide, and under the
-- column of buttons, which ends `ButtonsBottom` px from the top, or `TilesBottom` where it folds to
-- tiles. What is at the left edge slides out by `Slide` of the width of the layer. A chat that opens
-- within `OpensWithin` seconds of the start, and within `Settle` of the first time the game closed it,
-- was opened by Roblox.
local Chat = frozen({
	Clear = 6,
	BottomCenter = 458,
	ButtonsBottom = 382,
	TilesBottom = 168,
	Slide = 0.5,
	Settle = 3,
	OpensWithin = 10,
})

-- The short sentences without a panel at the top center, one at a time, under the Sleep bars and the row
-- of the cart: `Size` is their room, and the letters shrink to fit in it.
local Speech = frozen({
	-- As tall as one line: two would be smaller letters than one that shrinks.
	Size = Vector2.new(440, 38),
	Text = 30,
	Stroke = 3.5,
	Gap = 6,
	-- On a phone, how much of the screen it may reach down, and how far off the bottom it goes else.
	Lowest = 0.32,
	Bottom = 14,
	-- Those of the tutorial, in the color of its arrow.
	Fill = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("FF9BD6")),
	Outline = Color3.fromHex("7A0B4C"),
})

-- The order and the red edge of the screen while a beast is about to wake up (Config/Danger says when). The
-- edge takes `Depth` of each side of the screen and breathes
-- between `Strongest` and `Faintest`, two transparencies.
local Danger = frozen({
	Depth = Vector2.new(0.14, 0.2),
	Color = Color3.fromHex("FF1F2D"),
	Breathe = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	Leave = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Strongest = 0.25,
	Faintest = 0.75,
	Fill = ColorSequence.new(Color3.fromHex("FFE3A0"), Color3.fromHex("FF5A3C")),
	Outline = Color3.fromHex("4A0410"),
})

-- How a trip ended (UI/Hud/TripNews): a title of `Title` px over a line of `Line` px, on a dark band that
-- fades to its sides, with a sticker of `Icon` px beside the title. Each tone stays its seconds; one that
-- could not be said for `Late` seconds, its own or those of all, is old news.
local News = frozen({
	Size = Vector2.new(440, 84),
	Title = frozen({ Text = 42, Stroke = 4.5, Height = 0.58 }),
	Line = frozen({ Text = 26, Stroke = 3 }),
	Icon = 46,
	Gap = 4,
	Tilt = -10,
	Rays = 300,
	RaysFade = 0.72,
	Late = 8,
	Band = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.45),
		NumberSequenceKeypoint.new(0.75, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Dark = Color3.fromHex("140D18"),
	Tones = frozen({
		lost = frozen({
			Seconds = 3,
			Icon = "Sleep",
			Fill = ColorSequence.new(Color3.fromHex("FFD9A0"), Color3.fromHex("FF4A33")),
			Outline = Color3.fromHex("4A0410"),
		}),
		comfort = frozen({
			Seconds = 2.4,
			Icon = "Speed",
			Rays = Color3.fromHex("4FB4FD"),
			Fill = ColorSequence.new(Color3.fromHex("DDF9FF"), Color3.fromHex("3FA9FF")),
			Outline = Color3.fromHex("0A2A5C"),
		}),
		close = frozen({
			Seconds = 2.6,
			Icon = "Coin",
			Rays = Color3.fromHex("FFD23F"),
			Fill = ColorSequence.new(Color3.fromHex("FFF9B0"), Color3.fromHex("FFA800")),
			Outline = Color3.fromHex("5A2C00"),
		}),
		saved = frozen({
			Seconds = 1,
			Icon = "Calm",
			Rays = Color3.fromHex("7CF29A"),
			Fill = ColorSequence.new(Color3.fromHex("E6FFD9"), Color3.fromHex("3FD96A")),
			Outline = Color3.fromHex("0B4420"),
		}),
		chased = frozen({
			Seconds = 2.4,
			Icon = "Paw",
			Fill = ColorSequence.new(Color3.fromHex("FFE3A0"), Color3.fromHex("FF7A2C")),
			Outline = Color3.fromHex("3B0A3F"),
		}),
		-- Told once in a life, and where a beast is often about to wake up: it waits for longer.
		watch = frozen({
			Seconds = 2.6,
			Late = 20,
			Icon = "Sleep",
			Fill = ColorSequence.new(Color3.fromHex("FFF6C2"), Color3.fromHex("FFB52C")),
			Outline = Color3.fromHex("46210A"),
		}),
		outran = frozen({
			Seconds = 2.2,
			Icon = "Sprint",
			Rays = Color3.fromHex("7CF29A"),
			Fill = ColorSequence.new(Color3.fromHex("E6FFD9"), Color3.fromHex("3FD96A")),
			Outline = Color3.fromHex("0B4420"),
		}),
		helping = frozen({
			Seconds = 2,
			Icon = "Calm",
			Rays = Color3.fromHex("4FB4FD"),
			Fill = ColorSequence.new(Color3.fromHex("DDF9FF"), Color3.fromHex("3FA9FF")),
			Outline = Color3.fromHex("0A2A5C"),
		}),
		thanks = frozen({
			Seconds = 2.8,
			Icon = "Sparkles",
			Rays = Color3.fromHex("FF8AD0"),
			Fill = ColorSequence.new(Color3.fromHex("FFF0FA"), Color3.fromHex("FF6FBE")),
			Outline = Color3.fromHex("5A0A3C"),
		}),
	}),
})

-- The name of the biome the player walks into, over a row of paws, as many lit as it is hard: `Name` px
-- of letters over `Paw` px of paws, for `Seconds`.
local Zone = frozen({
	Width = 420,
	Text = 46,
	Stroke = 4.5,
	Name = 54,
	Paw = 30,
	Gap = 6,
	Lit = Color3.new(1, 1, 1),
	Dark = Color3.fromHex("2B2F3A"),
	Unlit = 0.35,
	Seconds = 2.6,
})

-- The film of a Legendary that appears (UI/Hud/LegendaryScene): `Seconds` long, from `From` to `To`
-- degrees round the beast and from `Far` to `Near` studs of it, `Height` over the ground and looking `Look`
-- over it; a beast that is not on this client after `FindSeconds` has none. Two bars of `Bar` of the
-- screen, and at `Title` of it the name of the beast over that of its biome, `Down` px lower.
local Scene = frozen({
	Seconds = 3.4,
	FindSeconds = 2,
	-- How long the film waits, once the beast is found, for the map around it to be drawn.
	DressSeconds = 1.5,
	-- A film cut sooner than this told nothing.
	Told = 1.5,
	From = -40,
	To = 25,
	Far = 36,
	Near = 21,
	Height = 10,
	Look = 5,
	Bar = 0.12,
	Dark = Color3.fromHex("0B0910"),
	Glow = Color3.fromHex("FFD86B"),
	Rays = 760,
	RaysFade = 0.6,
	Title = 0.25,
	Name = 72,
	Place = 36,
	Down = 66,
	Room = 16,
	Stroke = 5,
})

-- What the player trains for (UI/Hud/TrainingGoal), `Gap` px over the Stop button: a card of `Size` px with
-- the beast in a square of `Portrait` px that sticks out of it by `Outset`, its name over the bar and, at
-- its end, the mark that beast gets. Once there, the button that leads to it shows for `OfferSeconds`. While
-- the beast is over `FarSeconds` away it has the card for `Turns.Beast` seconds and the next rebirth for
-- `Turns.Rebirth`; at each turn the card hops from `Hop` of its size.
local Training = frozen({
	Size = Vector2.new(336, 68),
	Portrait = 76,
	Outset = 6,
	Gap = 8,
	Padding = 9,
	Name = 24,
	Bar = 28,
	Mark = Vector2.new(82, 32),
	MarkText = 20,
	MarkTilt = -5,
	Icon = 60,
	Face = ColorSequence.new(Color3.fromHex("3F5E93"), Color3.fromHex("1C2C50")),
	Button = Vector2.new(262, 62),
	OfferSeconds = 10,
	Turns = frozen({ Beast = 9, Rebirth = 4, FarSeconds = 20, Hop = 0.9 }),
})

-- The film of the first of its kind that the player brings home (UI/Hud/DeliveryScene): `Seconds` long, over
-- the own pen, seen from the plaza. The beast is a shadow until `Reveal`, `Share` of the height of the screen
-- tall with its middle at `At`; then its light turns on and what it makes counts up for `Count` seconds. A
-- delivery that finds the player busy waits `Wait` seconds at most.
local Premiere = frozen({
	Seconds = 3,
	Reveal = 0.8,
	Count = 0.6,
	Wait = 0.6,
	-- Fewer coins per second than these do not count up.
	Least = 10,
	From = 150,
	To = 190,
	Far = 34,
	Near = 26,
	Height = 15,
	Look = 4,
	At = 0.64,
	Share = 0.5,
	Dim = Color3.fromHex("3A3550"),
	-- The light of the very first beast of a player, whose rarity would give it a grey one.
	First = Color3.fromHex("FFD86B"),
	-- How much of a pale light there is in that of a mutation: Shadow is dark.
	Tint = 0.35,
})

-- What a rebirth gives (UI/Hud/RebirthScene), for `Seconds`: the coins it took count down to 0 and fly off
-- for `Spill` seconds; then its cards, of `Card` px and `Gap` px apart, come in one after another, `Stagger`
-- seconds apart, with their middle at `At` of the height of the screen. From `Take`, before the shot of the
-- new treadmill goes back, the camera sees the pen from inside its gate, in the terms of Scene. The cards
-- leave in the `Fly` seconds before `Pen`, that of the training to the counter of the Speed, and then,
-- without the title nor the rays, the pen is built again (PlotView). For who has less motion nothing leaves,
-- the camera stays and the pen is built at `Spill`. A tap ends it, but for the first `Deaf` seconds: it may
-- be the one that asked for the rebirth; and so does walking more than `Walked` studs. One that finds a
-- window open waits `Wait` seconds at most.
local Reborn = frozen({
	Seconds = 5.8,
	Take = 1.85,
	Walked = 1.5,
	Pen = 3,
	From = 156,
	To = 192,
	Far = 30,
	Near = 24,
	Height = 19,
	Look = 13,
	Spill = 1,
	Stagger = 0.22,
	Fly = 0.45,
	Deaf = 0.5,
	Wait = 0.6,
	At = 0.7,
	Card = Vector2.new(206, 112),
	Gap = 14,
	Icon = 62,
	Rise = 20,
	Main = 34,
	Sub = 24,
	Padding = 10,
	Small = 0.15,
	Coins = 14,
	Coin = 46,
	Reach = Vector2.new(330, 210),
	-- The last shot of the first one (UI/Hud/PajamasShot).
	Dress = ThemePajamas,
	Training = ColorSequence.new(Color3.fromHex("8FE3FC"), Color3.fromHex("1F6FE0")),
	Stay = ColorSequence.new(Color3.fromHex("A8F07A"), Color3.fromHex("2E9E3A")),
	Cart = ColorSequence.new(Color3.fromHex("FFD873"), Color3.fromHex("F0851E")),
})

return frozen({
	Buttons = Buttons,
	Counter = Counter,
	Meter = Meter,
	Goal = Goal,
	Compact = Compact,
	Cart = Cart,
	Chat = Chat,
	Speech = Speech,
	Danger = Danger,
	News = News,
	Zone = Zone,
	Scene = Scene,
	Training = Training,
	Bubble = ThemeBubble,
	Premiere = Premiere,
	Reborn = Reborn,
})
