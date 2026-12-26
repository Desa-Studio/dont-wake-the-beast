--!strict
-- ThemeSettings: the sizes and the timings of the settings panel and of its switches (decision D98).
-- It is a part of Theme, which hands it on as Theme.Settings: a screen requires Theme. Pixels on the
-- reference screen.

local frozen = table.freeze

return frozen({
	-- The window is as tall as its three rows and a few px more, so that no rounding of the scale makes
	-- them scroll.
	Window = Vector2.new(640, 364),
	-- The space around the rows and between them.
	Gap = 6,
	-- A row: its icon as a tilted sticker, its name and, at the right, what changes it.
	Row = frozen({ Height = 72, Icon = 50, Padding = 12 }),
	-- The row of the effects holds a line about the choice under its three buttons.
	Effects = frozen({
		Height = 96,
		Button = Vector2.new(110, 56),
		Gap = 10,
		Hint = 24,
		-- The check over the corner of the chosen button.
		Check = 30,
		CheckInset = 6,
	}),
	-- How far down the row of the pajamas their name is, and how to earn them, until they are earned.
	Locked = frozen({ Name = 0.33, How = 0.7 }),
	-- An On/Off switch: a track with a knob `Inset` px from its edges, which leaves room for a word.
	Switch = frozen({
		Size = Vector2.new(96, 56),
		Corner = 10,
		Inset = 4,
		Knob = 40,
		KnobCorner = 7,
		-- The lip under the knob, which gives it thickness, and its three ridges.
		Lip = 5,
		Ridge = frozen({ Width = 3, Height = 18, Gap = 7, Fade = 0.45 }),
		Text = 20,
		Stroke = 2.4,
		-- The shade at the top of the track, that sinks it.
		Shade = 0.45,
		Slide = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		-- A flash over the track each time it changes, from this transparency to nothing.
		Flash = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		FlashFade = 0.25,
	}),
	-- The icon of a row that is off fades, and it pops each time the row changes.
	IconOff = 0.55,
	IconPop = 1.25,
	Pop = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
})
