--!strict
-- CoverLook: the look of what covers the screen from the first instant until there is a world to see (T6 of spec
-- 008, H of spec 009). It is in ReplicatedFirst, before anything else of the game: here nothing is required, and
-- what the interface draws again, the moon of its clock, it takes from here.
local frozen = table.freeze

-- What covers the screen (FirstCover). The client has it stay `Settle` seconds after the world is drawn, for the
-- pieces to stand, and `Most` in all; `Alone` after the game came, it leaves without a client. It takes `Leave` to go
-- up. What is in px is so on a screen as tall as `Tall`, and grows and shrinks with it down to `Least`. The ground
-- starts at `Ground` of the height of the screen, with the beast, of `Share` of that height, `Sunk` into it; the moon,
-- its place and the glow around it are shares of the beast. The text goes at `TextAt`, grows by `Beat` each
-- `BeatSeconds` and has a copy `Drop` px under it; it takes `HushIn` to come in, with the tip (Tips) at `TipAt`.
local Cover = frozen({
	Most = 10,
	Settle = 0.7,
	Alone = 20,
	Leave = 0.45,
	Tall = 620,
	Least = 0.6,
	Sky = ColorSequence.new(Color3.fromHex("141033"), Color3.fromHex("4A3890")),
	Ground = 0.68,
	Soil = Color3.fromHex("2A1F5C"),
	Sunk = 0.03,
	Share = 0.6,
	Moon = 0.36,
	MoonAt = Vector2.new(0.84, 0.2),
	MoonTilt = -8,
	Glow = Color3.fromHex("B79BFF"),
	Glows = frozen({ 1.35, 1.75 }),
	GlowFade = 0.86,
	Hush = "Shh…",
	HushIn = 0.3,
	Text = 84,
	Font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy),
	Letters = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("DCEBF5")),
	Outline = Color3.fromHex("0C141A"),
	Stroke = 6,
	Drop = 5,
	TextAt = 0.82,
	Tip = 32,
	TipColor = Color3.fromHex("FFE08A"),
	TipStroke = 4,
	TipAt = 0.935,
	Beat = 0.03,
	BeatSeconds = 1.6,
})

-- A sleeping moon (MoonBall): a ball with craters and its eyes shut.
local Moon = frozen({
	Skin = ColorSequence.new(Color3.fromHex("FFFBE0"), Color3.fromHex("C9B8FF")),
	Ink = Color3.fromHex("2A1E4F"),
	Outline = 3,
	Crater = Color3.fromHex("A694E8"),
	CraterFade = 0.45,
})

-- A piece of the beast below: where its middle is and how large, in shares of it, and how round, 1 unless said.
export type SleeperPiece = {
	read Name: string,
	read At: Vector2,
	read Size: Vector2,
	read Color: string,
	read Turn: number?,
	read Round: number?,
	read IsOutlined: boolean?,
}

local COLORS: { [string]: Color3 } = {
	Fur = Color3.fromHex("5B5768"),
	Dark = Color3.fromHex("4B4758"),
	Pale = Color3.fromHex("6E697D"),
	Cream = Color3.fromHex("E9E2D2"),
	Spike = Color3.fromHex("FFB01F"),
	Ink = Color3.fromHex("1A1430"),
	Snore = Color3.fromHex("D9CFFF"),
}
table.freeze(COLORS)

local PIECES: { SleeperPiece } = {
	frozen({
		Name = "Tail",
		At = Vector2.new(0.12, 0.8),
		Size = Vector2.new(0.26, 0.16),
		Color = "Dark",
		Turn = -18,
		IsOutlined = true,
	}),
	frozen({
		Name = "Spike",
		At = Vector2.new(0.19, 0.51),
		Size = Vector2.new(0.13, 0.13),
		Color = "Spike",
		Turn = 30,
		Round = 0.15,
		IsOutlined = true,
	}),
	frozen({
		Name = "Spike",
		At = Vector2.new(0.34, 0.45),
		Size = Vector2.new(0.15, 0.15),
		Color = "Spike",
		Turn = 40,
		Round = 0.15,
		IsOutlined = true,
	}),
	frozen({
		Name = "Spike",
		At = Vector2.new(0.49, 0.41),
		Size = Vector2.new(0.16, 0.16),
		Color = "Spike",
		Turn = 47,
		Round = 0.15,
		IsOutlined = true,
	}),
	frozen({
		Name = "Spike",
		At = Vector2.new(0.64, 0.46),
		Size = Vector2.new(0.14, 0.14),
		Color = "Spike",
		Turn = 56,
		Round = 0.15,
		IsOutlined = true,
	}),
	frozen({
		Name = "Body",
		At = Vector2.new(0.45, 0.69),
		Size = Vector2.new(0.76, 0.54),
		Color = "Fur",
		IsOutlined = true,
	}),
	frozen({
		Name = "Belly",
		At = Vector2.new(0.38, 0.8),
		Size = Vector2.new(0.44, 0.26),
		Color = "Pale",
	}),
	frozen({
		Name = "Ear",
		At = Vector2.new(0.67, 0.66),
		Size = Vector2.new(0.1, 0.13),
		Color = "Dark",
		Turn = -20,
		IsOutlined = true,
	}),
	frozen({
		Name = "Ear",
		At = Vector2.new(0.87, 0.66),
		Size = Vector2.new(0.1, 0.13),
		Color = "Dark",
		Turn = 20,
		IsOutlined = true,
	}),
	frozen({
		Name = "Head",
		At = Vector2.new(0.77, 0.78),
		Size = Vector2.new(0.38, 0.3),
		Color = "Fur",
		IsOutlined = true,
	}),
	frozen({
		Name = "Stripe",
		At = Vector2.new(0.77, 0.76),
		Size = Vector2.new(0.11, 0.25),
		Color = "Cream",
	}),
	frozen({
		Name = "Muzzle",
		At = Vector2.new(0.77, 0.865),
		Size = Vector2.new(0.2, 0.125),
		Color = "Cream",
	}),
	frozen({
		Name = "Nose",
		At = Vector2.new(0.77, 0.83),
		Size = Vector2.new(0.065, 0.045),
		Color = "Ink",
	}),
	frozen({
		Name = "Eye",
		At = Vector2.new(0.67, 0.785),
		Size = Vector2.new(0.09, 0.022),
		Color = "Ink",
		Turn = 10,
	}),
	frozen({
		Name = "Eye",
		At = Vector2.new(0.87, 0.785),
		Size = Vector2.new(0.09, 0.022),
		Color = "Ink",
		Turn = -10,
	}),
	frozen({
		Name = "Paw",
		At = Vector2.new(0.5, 0.93),
		Size = Vector2.new(0.17, 0.09),
		Color = "Dark",
		IsOutlined = true,
	}),
	frozen({
		Name = "Paw",
		At = Vector2.new(0.65, 0.95),
		Size = Vector2.new(0.15, 0.08),
		Color = "Dark",
		IsOutlined = true,
	}),
}
table.freeze(PIECES)

local LETTER: { SleeperPiece } = {
	frozen({
		Name = "Top",
		At = Vector2.new(0.5, 0.2),
		Size = Vector2.new(0.8, 0.18),
		Color = "Snore",
		Round = 0.3,
	}),
	frozen({
		Name = "Slash",
		At = Vector2.new(0.5, 0.5),
		Size = Vector2.new(0.86, 0.18),
		Color = "Snore",
		Turn = -45,
		Round = 0.3,
	}),
	frozen({
		Name = "Bottom",
		At = Vector2.new(0.5, 0.8),
		Size = Vector2.new(0.8, 0.18),
		Color = "Snore",
		Round = 0.3,
	}),
}
table.freeze(LETTER)

-- The beast that sleeps on that cover (SleepingBeast), from the back to the front, after the Meadow Snoozer.
-- It grows by `Breath` each `BreathSeconds`; its `Snores` "z", of `Snore`, take `SnoreSeconds` to go up.
local Sleeper = frozen({
	Pieces = PIECES,
	Letter = LETTER,
	Outline = 5,
	Colors = COLORS,
	Breath = 0.025,
	BreathSeconds = 3,
	Snores = 3,
	Snore = 0.13,
	SnoreSeconds = 4,
	SnoreFrom = Vector2.new(1, 0.72),
	SnoreTo = Vector2.new(1.3, 0.12),
	Sway = 0.03,
	SnoreTurn = 10,
	-- How large it comes in, as a share of `Snore`, and the shares of its way in which it comes in and goes.
	SnoreLeast = 0.5,
	SnoreIn = 0.17,
	SnoreOut = 0.33,
})

return frozen({ Cover = Cover, Moon = Moon, Sleeper = Sleeper })
