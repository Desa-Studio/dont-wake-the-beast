--!strict
-- ThemeWonders: how the HUD says that a beast worth running for came (spec 007, J4). It is a part of Theme,
-- which hands it on as Theme.Wonders: a screen requires Theme. Pixels on the reference screen.

local frozen = table.freeze
local hex = Color3.fromHex

-- The letters, top to bottom, and their outline.
export type Tone = { read Fill: ColorSequence, read Outline: Color3 }

local function tone(top: string, bottom: string, outline: string): Tone
	return frozen({ Fill = ColorSequence.new(hex(top), hex(bottom)), Outline = hex(outline) })
end

local TONES: { [string]: Tone } = {
	Golden = tone("FFF6BE", "FFC21F", "6B3A00"),
	Crystal = tone("FFFFFF", "63DBFF", "0B3F73"),
	Shadow = tone("F3DCFF", "A64DFF", "1E0640"),
	Star = tone("FFFFFF", "FFD75A", "7A4200"),
	-- Two players and a beast: the pink of the thanks (Theme.Hud.News).
	Rescue = tone("FFF0FA", "FF6FBE", "5A0A3C"),
}
frozen(TONES)

return frozen({
	Tones = TONES,
	-- One thing said, in one or two lines; and the title of a Shadow over it. On a big screen they go under
	-- the clock of the night, `Under` px off it: at its side the longest names have no room.
	-- Both end over the counters, which are at their side, on a screen that draws them bigger too.
	Line = Vector2.new(560, 44),
	Under = 6,
	-- How tall both are at the bottom of a phone, between the thumbs.
	Low = frozen({ Title = 46, Line = 38 }),
	Text = 30,
	Title = 54,
	TitleText = 48,
	Stroke = 4,
	-- How long each stays, and how long one waits for its turn before it is no news.
	Seconds = 4,
	TitleSeconds = 5,
	WaitSeconds = 6,
})
