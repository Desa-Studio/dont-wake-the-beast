--!strict
-- ThemeMore: the sizes of the More menu of the phone, of its marks and of the settings button (decision
-- D103). It is a part of Theme, which hands it on as Theme.More: a screen requires Theme. Pixels on the
-- reference screen.

local frozen = table.freeze

return frozen({
	-- The window of the menu: a row of tiles `Gap` px apart over a panel of glass, `Inset` px inside
	-- the body.
	Window = Vector2.new(590, 262),
	Gap = 12,
	Inset = 8,
	-- A tile of the menu: its icon, with its middle `Center` px from the top, over a label `Text` px
	-- tall, `Padding` px from the sides.
	Tile = frozen({
		Size = Vector2.new(170, 130),
		Icon = 82,
		Center = 45,
		Text = 36,
		Padding = 8,
	}),
	-- The settings button: an icon alone, `Row` rows under the shop button.
	Settings = frozen({ Size = Vector2.new(56, 56), Icon = 42, Center = 25, Text = 0, Padding = 0 }),
	SettingsRow = 1,
	-- The mark of a button with something new inside: a red disc with a "!" over its top right corner,
	-- its middle `Inset` px in from both sides.
	Mark = frozen({ Size = 28, Inset = 9, Stroke = 3, Text = 22, TextStroke = 2 }),
})
