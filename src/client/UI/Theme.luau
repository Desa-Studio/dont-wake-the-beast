--!strict
-- Theme: every color, font, size and timing of the interface, ported from the design tokens of
-- Stud UI Clean (MIT, decision D44). A piece reads its numbers here and nowhere else. Sizes are
-- pixels on the reference screen; App scales a whole layer to the real one.
local CartTheme = require(script.Parent.CartTheme)
local Palette = require(script.Parent.Palette)
local ThemeCollection = require(script.Parent.ThemeCollection)
local ThemeGuide = require(script.Parent.ThemeGuide)
local ThemeHud = require(script.Parent.ThemeHud)
local ThemeMore = require(script.Parent.ThemeMore)
local ThemeSettings = require(script.Parent.ThemeSettings)
local ThemeShop = require(script.Parent.ThemeShop)
local ThemeStands = require(script.Parent.ThemeStands)

export type ButtonTheme = Palette.ButtonTheme
export type Rarity = Palette.Rarity
export type Tone = Palette.Tone

-- A diagonal reflection: `Bands` holds from, to and transparency of each band, one after another.
export type Shine = { read Turn: number, read Bands: { number } }

-- A face is a gradient under reflections, studs or gloss, a double bevel and a glow line.
export type FaceShape = {
	-- 0 leaves the corners sharp, which is the look of a stud button.
	read Corner: number,
	read Studs: boolean,
	read Gloss: boolean,
	-- The light reflection first, the dark streak second.
	read Shines: { Shine },
}

-- `Lift` is how far above the center of the button its label sits.
export type TextShape =
	{ read Font: Font, read Size: number, read Stroke: number, read Lift: number }

export type ButtonStyle = "Stud" | "Small" | "Glossy" | "Chunky"

export type ButtonShape = {
	read Size: Vector2,
	read Corner: number,
	read Lip: number,
	-- How much shorter than the button its face is: the outline, the lip and what shows of it.
	read FaceCut: number,
	read Face: FaceShape,
	read Text: TextShape,
}

export type TextSize = { read Height: number, read Size: number, read Stroke: number }

local frozen = table.freeze

local function shine(turn: number, ...: number): Shine
	return frozen({ Turn = turn, Bands = frozen({ ... }) })
end

local function face(
	corner: number,
	finish: "studs" | "gloss" | "plain",
	shines: { Shine }
): FaceShape
	local shape: FaceShape =
		{ Corner = corner, Studs = finish == "studs", Gloss = finish == "gloss", Shines = shines }
	return frozen(shape)
end

local HUD_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
local HEAVY_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local BOLD_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)

local STUD_SHINES = {
	shine(60.57, 0.326, 0.391, 0.74, 0.538, 0.572, 0.76, 0.641, 0.694, 0.79),
	shine(60.57, 0.448, 0.494, 0.92),
}
local GLOSSY_SHINES = { shine(62.2, 0.28, 0.33, 0.8, 0.34, 0.35, 0.82, 0.54, 0.58, 0.84) }
local CHUNKY_SHINES = { shine(34.14, 0.002, 0.239, 0.86, 0.242, 0.28, 0.86) }
local HEADER_SHINES = {
	shine(78.61, 0.287, 0.301, 0.74, 0.304, 0.306, 0.69, 0.317, 0.326, 0.79),
	shine(78.61, 0.31, 0.316, 0.93, 0.363, 0.369, 0.93, 0.415, 0.422, 0.93),
}

-- Stud is the button of the HUD and the menus, Small the same for what always shows, Glossy the one that
-- buys, Chunky the one of the header of a window. The label of a glossy face has no offset copy.
local BUTTONS: { [string]: ButtonShape } = {
	Stud = frozen({
		Size = Vector2.new(179, 65),
		Corner = 0,
		Lip = 4,
		FaceCut = 8,
		Face = face(0, "studs", STUD_SHINES),
		Text = frozen({ Font = HUD_FONT, Size = 30, Stroke = 3, Lift = 3 }),
	}),
	Small = frozen({
		Size = Vector2.new(148, 54),
		Corner = 0,
		Lip = 4,
		FaceCut = 8,
		Face = face(0, "studs", STUD_SHINES),
		Text = frozen({ Font = HUD_FONT, Size = 25, Stroke = 2.6, Lift = 3 }),
	}),
	Glossy = frozen({
		Size = Vector2.new(142, 49),
		Corner = 5,
		Lip = 8,
		FaceCut = 7,
		Face = face(3, "gloss", GLOSSY_SHINES),
		Text = frozen({ Font = HEAVY_FONT, Size = 32, Stroke = 2.6, Lift = 3 }),
	}),
	Chunky = frozen({
		Size = Vector2.new(146, 56),
		Corner = 6,
		Lip = 10,
		FaceCut = 8,
		Face = face(4, "plain", CHUNKY_SHINES),
		Text = frozen({ Font = HEAVY_FONT, Size = 31, Stroke = 3, Lift = 1 }),
	}),
}
frozen(BUTTONS)

local TEXT_SIZES: { [string]: TextSize } = {
	small = frozen({ Height = 24, Size = 18, Stroke = 2.2 }),
	body = frozen({ Height = 30, Size = 22, Stroke = 2.6 }),
	title = frozen({ Height = 60, Size = 50, Stroke = 4 }),
}
frozen(TEXT_SIZES)

-- Pixels on the reference screen; a number below 1 is a fraction of the piece or a transparency.
local Sizes = frozen({
	-- The reference screen and how far a layer may shrink or grow away from it. The floor keeps
	-- a touch area real: below it, a small phone shows less of the layer instead of shrinking it.
	Reference = Vector2.new(1050, 620),
	MinScale = 0.8,
	MaxScale = 1.18,
	-- The smallest side of anything pressable: at MinScale it is still 44.8 real px, the area a
	-- finger hits reliably.
	MinTouch = 56,
	Outline = 2,
	-- How far below a label its offset copy sits.
	TextOffset = 2,
	Bevel = frozen({ Inset = 2, Stroke = 1, Fade = 0.3, Faint = 0.72 }),
	-- The glow line under a face: strong in the theme's own color, faint in white.
	Glow = frozen({ Height = 2, Fade = 0.25, Faint = 0.6 }),
	Studs = frozen({ Tile = 56, Turn = 55, Fade = 0.45, Flat = 0.82 }),
	-- A glossy face runs diagonally under a classic gloss.
	Gloss = frozen({ Height = 0.55, Fade = 0.8, Turn = 28 }),
	Focus = frozen({ Stroke = 3, Gap = 4 }),
	Buttons = BUTTONS,
	-- The icon of a button is a tilted sticker at its left; the label takes the rest.
	ButtonIcon = frozen({ Size = 0.74, Center = 0.58, Tilt = -8, Lift = 2 }),
	-- A button folded to a tile, for a phone: its icon over a short label.
	ButtonTile = frozen({
		Size = Vector2.new(80, 72),
		Icon = 44,
		Center = 24,
		Text = 22,
		Padding = 5,
	}),
	ButtonText = frozen({ Start = 1.05, Height = 0.62, Padding = 9, DisabledFade = 0.45 }),
	Text = TEXT_SIZES,
	-- `Size` is the largest a window takes; `Margin` keeps it, and the sticker that overflows its
	-- corner, inside a layer that is smaller. On a big screen, where the layers stop growing at MaxScale,
	-- a window goes on, up to `MaxGrowth` times, so that it is read from where a PC or a TV is watched.
	Window = frozen({
		Size = Vector2.new(640, 470),
		Margin = 16,
		Header = 78,
		Corner = 4,
		MaxGrowth = 2,
		-- On a phone, a layer lower than `Below`: nearly the whole screen for the content. A window as
		-- wide as `Size` or without a size of its own gets `Width`.
		Compact = frozen({
			Below = ThemeHud.Compact.Height,
			Margin = 8,
			Header = 60,
			Width = 740,
			Icon = 74,
			Title = 40,
			Start = 68,
		}),
	}),
	WindowLine = frozen({ Stroke = 1.5, Fade = 0.62, Rise = 21 }),
	WindowIcon = frozen({ Size = 96, Tilt = -10, Overflow = 14 }),
	WindowTitle = frozen({ Start = 86, Padding = 24 }),
	-- `Order` puts the close button after the content when the gamepad focus enters a window.
	WindowClose = frozen({ Size = 55, Inset = 41, Lift = 2, Order = 100 }),
	HeaderFace = face(2, "studs", HEADER_SHINES),
	Bar = frozen({ Size = Vector2.new(240, 30), Corner = 6, Stroke = 2.5, LineFade = 0.45 }),
	BarGloss = frozen({ Height = 0.28, Inset = 3, Fade = 0.55 }),
	BarPulse = frozen({ Stroke = 2, Fade = 0.35 }),
	Slot = frozen({ Size = 80, Stroke = 3, Line = 1.4, LineFade = 0.15, Inset = 8, Fade = 0.35 }),
	SlotContent = frozen({
		Icon = 0.62,
		Lift = 0.06,
		Tint = 0.6,
		Rays = 1.6,
		RaysFade = 0.45,
		Tag = Vector2.new(0.2, 0.82),
	}),
	SlotQuantity = frozen({ Width = 44, Height = 20, Inset = 6, Size = 15, Stroke = 2.4 }),
	IconTile = frozen({ Corner = 0.22, Stroke = 2, Letter = 0.6 }),
	Toast = frozen({ Size = Vector2.new(360, 52), Gap = 8, Waiting = 3, Top = 16, ZIndex = 100 }),
	-- `Rise` px over and under the text leave room for the two lines of a long message.
	ToastPanel = frozen({ Corner = 6, Stroke = 3, Padding = 14, Rise = 5, LineFade = 0.35 }),
	-- The Capture button sits in the bottom-right corner of the HUD, clear of the edge, with the
	-- bar of the hold over it. On touch it goes above Roblox's jump button: `Gap` over it when the
	-- button can be measured, `TouchClearance` off the bottom when it cannot.
	CaptureButton = frozen({ Margin = 24, Gap = 8, TouchClearance = 200, Badge = 36 }),
	-- Sprint and then Calm stack over the Capture button and its bar, `Gap` apart, in its corner
	-- and clear of the jump button the same way.
	TripButtons = frozen({ Gap = 8 }),
	-- The Sleep bars hang from the top center of the HUD, one row per carried beast, each with its
	-- icon as a tilted sticker at the left.
	-- From `PairFrom` beasts on, which only a cart holds, the rows go in two columns of smaller ones.
	SleepBar = frozen({ Top = 12, Icon = 44, Gap = 6, Tilt = -8, PairFrom = 3, PairIcon = 36 }),
	-- A sticker with one word, such as the size of a beast.
	Tag = frozen({
		Size = Vector2.new(58, 26),
		Corner = 6,
		Stroke = 2,
		Tilt = -8,
		Text = 17,
		TextStroke = 2,
	}),
	-- The mark over a sleeping beast: a pill of `Size` real px, `Compact` times that on a phone, with
	-- the icon at its left, floating `Lift` studs over the beast's body; a beast too heavy pulses. Two
	-- marks stay `Gap` px apart, or only the one of the nearer beast shows: the one that showed counts as
	-- `KeepStuds` nearer.
	WeightMark = frozen({
		Size = Vector2.new(170, 48),
		Lift = 7,
		Icon = 44,
		Corner = 12,
		Stroke = 3,
		Text = 26,
		TextStroke = 2.6,
		Padding = 6,
		Tilt = -8,
		Compact = 0.6,
		Gap = 6,
		KeepStuds = 2,
	}),
})

local Motion = frozen({
	-- An instant press and a springy release are the feel of the style.
	Hover = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Press = TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Release = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	HoverScale = 1.05,
	PressScale = 0.92,
	-- A window bounces in from below and leaves faster than it came.
	WindowOpen = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	WindowSlide = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	WindowClose = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	Window = frozen({ OpenScale = 0.86, CloseScale = 0.88, OpenOffset = 24, CloseOffset = 18 }),
	-- Degrees per second of everything that spins.
	SpinSpeed = 20,
	-- A pulse grows a scale or a stroke by a fraction, at `Speed` radians per second.
	Pulse = frozen({ Scale = 0.08, Stroke = 0.5, Speed = 4 }),
	-- How often the loop looks again at what is hidden: what is not drawn does not move.
	VisibilityCheckSeconds = 0.25,
	-- A label pops when its text changes.
	Pop = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	PopScale = 1.1,
	ToastIn = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	ToastOut = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	-- A toast leaves after `Seconds`, or after `Hurried` when another waits for its place.
	Toast = frozen({ InScale = 0.6, OutScale = 0.5, Seconds = 2.6, Hurried = 1.2 }),
})

-- R001-T042: the economy HUD and the panels of the pen. Pixels on the reference screen.
local Panels = frozen({
	-- How long the second press that confirms a sale may wait, and how long the coin counter
	-- takes to reach a new balance.
	ConfirmSeconds = 3,
	-- A second press sooner than this after the first is a double tap and confirms nothing.
	DoubleTapSeconds = 0.3,
	CountSeconds = 0.4,
	-- Inside a window: the space around the content, and between rows and cards.
	Padding = 12,
	Gap = 8,
	-- One beast of the pen: its slot over its name, in up to two lines, and what it makes. As wide as
	-- "Tiny Crystal Meadow Snoozer" needs to be read on a phone; three never fitted in a row.
	Card = Vector2.new(144, 152),
	-- The column of the pen panel with the count, the chosen beast and the sale.
	Detail = 220,
	-- One row of the upgrades panel: the room of its level at the right of the name, and its button, with
	-- `Note` px under it for what is missing.
	Row = frozen({
		Height = 84,
		Icon = 60,
		Level = 82,
		Button = Vector2.new(176, 52),
		Note = 24,
	}),
	-- What a list of the full pen prompt holds per beast.
	Choice = frozen({ Height = 66, Button = Vector2.new(170, 52), Tag = 58, Gem = 22 }),
	-- The gem of a mutation over a corner of its beast.
	Gem = 30,
	-- What a panel with nothing to show says in its place: a drawing over turning rays, a sentence and
	-- the button that fills it.
	Poster = frozen({
		Drawing = 104,
		Icon = 88,
		Rays = 1.7,
		RaysFade = 0.55,
		Title = 44,
		Button = Vector2.new(190, 56),
	}),
	-- The gray cards of a panel that waits for the server, and the seconds until it says so.
	Waiting = frozen({
		Width = 600,
		SlowSeconds = 10,
		Pen = frozen({ Count = 4, Size = Vector2.new(140, 200) }),
		Upgrades = frozen({ Count = 3, Size = Vector2.new(600, 68) }),
		Rebirth = frozen({ Count = 2, Size = Vector2.new(294, 200) }),
	}),
})

-- R001-T055: the progress HUD and the rebirth panel. Pixels on the reference screen.
local Progress = frozen({
	-- The Energy Drink: its caption over a glossy button that buys.
	Drink = frozen({ Caption = 26, Button = Vector2.new(170, 52) }),
	-- px from the bottom edge of the HUD to the Train and Stop button, centered.
	PromptBottom = 28,
	-- How often the prompt and the drink look again at where the character stands.
	CheckSeconds = 0.25,
	-- The rebirth panel: the two bars at the top, what goes and what stays under them, and at the bottom,
	-- always in sight, the reward beside the button. `Treadmill` is the share of the reward's line that
	-- the treadmill takes. The lines of the two lists are lower on a phone, where all of them must fit.
	Rebirth = frozen({
		Bar = 34,
		Bottom = 64,
		Button = Vector2.new(230, 56),
		Icon = 32,
		Treadmill = 0.66,
		Check = 30,
		Badge = 26,
		Wide = frozen({ Heading = 44, Line = 34 }),
		Compact = frozen({ Heading = 32, Line = 24 }),
	}),
})

local Fonts = frozen({
	-- The HUD and the labels of the stud buttons.
	Hud = HUD_FONT,
	-- Everything inside a window.
	Heavy = HEAVY_FONT,
	-- Descriptions: the only text that breathes.
	Bold = BOLD_FONT,
})

return frozen({
	Colors = Palette.Colors,
	ButtonThemes = Palette.ButtonThemes,
	Rarities = Palette.Rarities,
	Fonts = Fonts,
	Sizes = Sizes,
	Motion = Motion,
	Panels = Panels,
	Progress = Progress,
	Hud = ThemeHud,
	Cart = ThemeHud.Cart,
	Biomes = CartTheme.Biomes,
	Compact = ThemeHud.Compact,
	Chat = ThemeHud.Chat,
	Shop = ThemeShop,
	Guide = ThemeGuide,
	More = ThemeMore,
	Collection = ThemeCollection,
	Settings = ThemeSettings,
	Stands = ThemeStands,
})
