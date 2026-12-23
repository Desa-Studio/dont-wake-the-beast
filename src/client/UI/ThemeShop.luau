--!strict
-- ThemeShop: the sizes and the colors of the shop button and the shop panel. It is a part of Theme,
-- which hands it on as Theme.Shop: a screen requires Theme. Pixels on the reference screen.

local frozen = table.freeze

-- A gradient of two colors (0xRRGGBB), top to bottom.
local function scene(top: number, bottom: number): ColorSequence
	return ColorSequence.new(
		Color3.fromHex(string.format("%06X", top)),
		Color3.fromHex(string.format("%06X", bottom))
	)
end

-- What is behind the icon of a row, by its group.
local SCENES: { [string]: ColorSequence } = {
	Speed = scene(0x6FD0FF, 0x1668E0),
	Passes = scene(0xD88CFF, 0x6A1FD0),
	Coins = scene(0xFFE05A, 0xF08A10),
	Helpers = scene(0xB2FF58, 0x34B012),
}
frozen(SCENES)

return frozen({
	-- The sign of the Robux: Roblox draws it in any font.
	Robux = utf8.char(0xE002),
	-- The button of the HUD, at the right of those of the panels, `Gap` px from them and `Clear` px
	-- from the Sleep bars. On a phone, or where a whole one does not fit, a tile as wide as the room.
	Button = frozen({ Size = Vector2.new(152, 60), Gap = 0, Clear = 6 }),
	-- The ribbon that names a group; its note takes `Note` of the width.
	Ribbon = frozen({ Height = 36, Padding = 12, Note = 0.68, Corner = 6 }),
	-- One row: the picture at its left, the words after it and the button at its right.
	Row = frozen({
		Height = 76,
		Picture = 60,
		Icon = 48,
		Badge = 28,
		Button = Vector2.new(190, 56),
		-- The heights of its lines when there are three.
		Packed = frozen({ Body = 26, Small = 20 }),
		-- The third line, which is news and not what the row does.
		Note = scene(0xFFF3A8, 0xFFC43D),
		Rays = 1.6,
		RaysFade = 0.55,
		Shade = 0.45,
	}),
	-- The steps of the Speed ladder at the bottom of its row, one cell each: those the player has are lit
	-- and the one to buy has an outline. `Top` px of the card stay over them and `Bottom` px under them.
	Track = frozen({
		Top = 4,
		Height = 28,
		Bottom = 10,
		Gap = 6,
		Corner = 6,
		Stroke = 2,
		Next = 3,
		-- The number of a step the player lacks.
		Off = scene(0x9FB3D1, 0x7489AB),
	}),
	Scenes = SCENES,
	-- The gray cards that stand for the rows until the server sends the shop.
	Waiting = frozen({ Count = 3, Size = Vector2.new(600, 68) }),
})
