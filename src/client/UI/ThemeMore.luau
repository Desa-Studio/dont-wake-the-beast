--!strict
-- ThemeMore: the sizes of the menu and of the marks of the buttons that lead to something new. It is a
-- part of Theme, which hands it on as Theme.More: a screen requires Theme. Pixels on the reference
-- screen.

local frozen = table.freeze

return frozen({
	-- The window of the menu: rows of `Columns` tiles `Gap` px apart over a panel of glass, as tall as the
	-- smallest phone lets.
	Window = Vector2.new(674, 324),
	Columns = 4,
	Gap = 10,
	-- A tile of the menu: its icon, with its middle `Center` px from the top, over a label `Text` px
	-- tall, `Padding` px from the sides.
	Tile = frozen({
		Size = Vector2.new(150, 92),
		Icon = 58,
		Center = 33,
		Text = 24,
		Padding = 5,
	}),
	-- The mark of a button with something new inside: a red disc with a "!" over its top right corner,
	-- its middle `Inset` px in from both sides.
	Mark = frozen({ Size = 28, Inset = 2, Stroke = 3, Text = 22, TextStroke = 2 }),
})
