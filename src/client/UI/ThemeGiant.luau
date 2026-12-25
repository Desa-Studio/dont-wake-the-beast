--!strict
-- ThemeGiant: the bar of the giant that wakes up and the eye beside it (UI/Hud/GiantBar, spec 007, G1). It
-- is a part of Theme, which hands it on: a screen requires Theme. Pixels on the reference screen.

local frozen = table.freeze
local hex = Color3.fromHex

-- The bar: its eye at the left, the name of what to do over the calm it has and, at the right, room for the arrow
-- that says which way it is, as large as its eye: smaller, nobody read it on a phone. With a beast in the arms, or in
-- the tutorial, only the line shows, `Line` px.
local Bar = frozen({
	Size = Vector2.new(436, 70),
	Line = Vector2.new(330, 34),
	Eye = 62,
	Gap = 8,
	Title = 34,
	Track = 28,
	Arrow = 56,
	Text = 28,
	LineText = 24,
	Stroke = 3.4,
	-- How often it looks at the time and at where the player is, in seconds.
	LookSeconds = 0.1,
	-- For how long it tells of a giant, and of how it ended, to who is in the tutorial.
	NewsSeconds = 4,
	-- The lines, by what goes on.
	Waking = ColorSequence.new(hex("FFF3C4"), hex("FFB02E")),
	Asleep = ColorSequence.new(hex("E4FFD9"), hex("7BE08A")),
	Sneezed = ColorSequence.new(hex("FFFFFF"), hex("9FE3FF")),
	Outline = hex("4A1E00"),
})

-- The eye, in shares of its side. It is that of the giants of the map: amber with a slit.
local Eye = frozen({
	White = ColorSequence.new(hex("FFF8E1"), hex("E9CF9A")),
	Iris = ColorSequence.new(hex("FFD75A"), hex("F27A1A")),
	Pupil = hex("2A1206"),
	Lid = ColorSequence.new(hex("A98B5C"), hex("7A5F3A")),
	Outline = hex("3A2412"),
	Stroke = 3,
	IrisSize = 0.62,
	PupilSize = Vector2.new(0.24, 0.8),
	Glint = 0.2,
	-- How much of it the lids leave in sight when it is wide open.
	Widest = 0.9,
	-- How long the lids take to follow, in seconds.
	Follow = 0.25,
})

return frozen({ Bar = Bar, Eye = Eye })
