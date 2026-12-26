--!strict
-- ThemeNight: the clock of the night (UI/Hud/NightClock) and the colours of its news (spec 007, J1). It is
-- a part of Theme, which hands it on: a screen requires Theme. Pixels on the reference screen.
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local CoverLook = require(ReplicatedFirst.First.CoverLook)
local Palette = require(script.Parent.Palette)

local frozen = table.freeze
local hex = Color3.fromHex

-- How the moon looks: asleep, about to fall, golden, or the sun that wakes up.
export type MoonFace = "Moon" | "Alarm" | "Gold" | "Sun"

-- The colours of its ball and of its rays.
local Faces: { [MoonFace]: { read Skin: ColorSequence, read Rays: Color3 } } = {
	Moon = frozen({
		Skin = CoverLook.Moon.Skin,
		Rays = hex("B79BFF"),
	}),
	Alarm = frozen({
		Skin = ColorSequence.new(hex("FFE3A0"), hex("FF6A5C")),
		Rays = hex("FF8A70"),
	}),
	Gold = frozen({
		Skin = ColorSequence.new(hex("FFF9C9"), hex("FFB52E")),
		Rays = hex("FFD65A"),
	}),
	Sun = frozen({
		Skin = ColorSequence.new(hex("FFF6A8"), hex("FF9A3D")),
		Rays = hex("FFE07A"),
	}),
}
frozen(Faces)

-- The sleeping moon of the clock: a face with its eyes shut, all in shares of its side.
local Moon = frozen({
	Size = 46,
	Outline = CoverLook.Moon.Outline,
	Tilt = -8,
	Faces = Faces,
	-- How wide what turns behind it is, in moons.
	Rays = 1.85,
	RaysFade = 0.55,
	-- How many times as big it is while it is about to fall: with its beat and the rebound of `Grow` it stays
	-- in the gap the clock leaves it.
	Grown = 1.12,
	Grow = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
})

-- The clock: on a big layer, `Left` and `Top` px from its corner, beside the buttons; on a phone it is one
-- more counter, with `Above` of them over it. The caption goes under the time.
local Clock = frozen({
	-- It ends before the goal at the middle of the narrowest screen that is not a phone (1,050 px).
	Size = Vector2.new(166, 58),
	Left = 178,
	Top = 14,
	Above = 3,
	-- What is empty under its caption: on a phone too low for both, Capture starts there.
	Air = 1,
	-- Room for the moon to grow without covering the time.
	Gap = 14,
	-- How often it looks at the time left, in seconds.
	LookSeconds = 0.1,
	-- For how long after the dawn of a Golden Moon a phone has it, in seconds: enough to read it.
	MoonSeconds = 6,
	-- The medal that says a Legendary comes, over the edge of the moon.
	Medal = 26,
	Time = ColorSequence.new(hex("FFFFFF"), hex("CFC2FF")),
	Alarm = ColorSequence.new(hex("FFD0C2"), hex("FF3B3B")),
	Legendary = ColorSequence.new(hex("FFF7C2"), hex("FFB300")),
})

-- How the banner looks for each piece of news: its colours, its halo and the face of its moon; without
-- one it wears a paw.
export type NewsName = "Legendary" | "Story" | "Night" | "Golden" | "Dawn" | "Stray" | "Peddler"
export type NewsLook = {
	read Colors: Palette.ButtonTheme,
	read Halo: Color3,
	read Face: MoonFace?,
}

-- Deep blue with stars' light on its edges.
local MIDNIGHT: Palette.ButtonTheme = frozen({
	Face = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("8E7BFF")),
		ColorSequenceKeypoint.new(0.45, hex("5140D6")),
		ColorSequenceKeypoint.new(1, hex("2B1F8F")),
	}),
	Lip = ColorSequence.new(hex("1C1366"), hex("0F0A3D")),
	Outline = hex("120B3A"),
	Text = hex("160E47"),
	Glow = hex("B9A8FF"),
	Bevel = hex("CFC4FF"),
})

local News: { [NewsName]: NewsLook } = {
	Legendary = frozen({
		Colors = Palette.ButtonThemes.yellow,
		Halo = Palette.Colors.Highlight,
		Face = nil :: MoonFace?,
	}) :: NewsLook,
	Story = frozen({
		Colors = Palette.ButtonThemes.yellow,
		Halo = hex("FFE07A"),
		Face = nil :: MoonFace?,
	}) :: NewsLook,
	Night = frozen({ Colors = MIDNIGHT, Halo = hex("B9A8FF"), Face = "Moon" :: MoonFace }) :: NewsLook,
	Golden = frozen({
		Colors = Palette.ButtonThemes.yellow,
		Halo = hex("FFE07A"),
		Face = "Gold" :: MoonFace,
	}) :: NewsLook,
	Stray = frozen({
		Colors = Palette.ButtonThemes.blue,
		Halo = hex("8FF5E4"),
		Face = nil :: MoonFace?,
	}) :: NewsLook,
	Peddler = frozen({
		Colors = Palette.ButtonThemes.purple,
		Halo = hex("FFD98A"),
		Face = "Moon" :: MoonFace,
	}) :: NewsLook,
	Dawn = frozen({
		Colors = Palette.ButtonThemes.orange,
		Halo = hex("FFD98A"),
		Face = "Sun" :: MoonFace,
	}) :: NewsLook,
}
frozen(News)

return frozen({ Moon = Moon, Clock = Clock, News = News })
