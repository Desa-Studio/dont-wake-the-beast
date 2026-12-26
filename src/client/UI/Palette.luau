--!strict
-- Palette: the colors of the interface, ported from the design tokens of Stud UI Clean (MIT,
-- decision D44). It is the color half of Theme, which hands it on: a piece requires Theme.

export type ButtonTheme = {
	-- The bright gradient of the face and the dark one of the bottom lip, top to bottom.
	read Face: ColorSequence,
	read Lip: ColorSequence,
	-- The darkest tone of the hue: the outline around the button and its dark reflection.
	read Outline: Color3,
	-- The outline of the label and its offset copy: a dark tint of the hue, never black.
	read Text: Color3,
	-- The glow line under the face and the inner bevel; white when absent.
	read Glow: Color3?,
	read Bevel: Color3?,
}

export type Rarity = { read Order: number, read Label: ColorSequence, read Face: ColorSequence }

export type Tone = { read Fill: ColorSequence, read Pulses: boolean }

local frozen = table.freeze

local function hex(code: number): Color3
	return Color3.fromHex(string.format("%06X", code))
end

-- A gradient from pairs of position (0 to 1) and color (0xRRGGBB).
local function ramp(stops: { number }): ColorSequence
	local keypoints = {}
	for index = 1, #stops, 2 do
		table.insert(keypoints, ColorSequenceKeypoint.new(stops[index], hex(stops[index + 1])))
	end
	return ColorSequence.new(keypoints)
end

-- A gradient of colors (0xRRGGBB) spread evenly from top to bottom.
local function even(...: number): ColorSequence
	local colors = { ... }
	local keypoints = {}
	for index, code in colors do
		local position = (index - 1) / (#colors - 1)
		table.insert(keypoints, ColorSequenceKeypoint.new(position, hex(code)))
	end
	return ColorSequence.new(keypoints)
end

-- A button theme from its two gradients and its tints (0xRRGGBB): outline, text outline and,
-- for the themes that carry their own, glow and bevel.
local function button(face: ColorSequence, lip: ColorSequence, tints: { number }): ButtonTheme
	local theme: ButtonTheme = {
		Face = face,
		Lip = lip,
		Outline = hex(tints[1]),
		Text = hex(tints[2]),
		Glow = if tints[3] then hex(tints[3]) else nil,
		Bevel = if tints[4] then hex(tints[4]) else nil,
	}
	return frozen(theme)
end

local function rarity(order: number, label: ColorSequence, face: ColorSequence): Rarity
	return frozen({ Order = order, Label = label, Face = face })
end

-- What a color means: green confirms and pays with coins, purple is Robux, red locks or
-- destroys, blue navigates, yellow and orange are premium, gray is done. `orange` and `close`
-- are made for the Chunky style, `robux` and `cash` for the Glossy one.
local BUTTON_THEMES: { [string]: ButtonTheme } = {
	green = button(
		ramp({ 0, 0xF3FE55, 0.22, 0xC8FE03, 0.33, 0xAEFF00, 0.8, 0x48FE00, 1, 0x32FB10 }),
		ramp({ 0, 0x088306, 0.4, 0x068A03, 0.7, 0x108507, 1, 0x16660A }),
		{ 0x0F3304, 0x1A2402 }
	),
	red = button(
		even(0xFD027A, 0xFF004D, 0xEF020E),
		even(0x8C0000, 0x620407),
		{ 0x2A0410, 0x26020A }
	),
	blue = button(
		ramp({ 0, 0x8FE3FC, 0.5, 0x4FB4FD, 0.85, 0x1F8EF5, 1, 0x0C78EF }),
		ramp({ 0, 0x02447D, 0.6, 0x014882, 0.8, 0x064477, 1, 0x093A5A }),
		{ 0x012E33, 0x022826 }
	),
	yellow = button(
		even(0xFFF082, 0xFFCE32, 0xFFA000),
		even(0xAA6400, 0x783C00),
		{ 0x3C2000, 0x462800 }
	),
	purple = button(
		even(0xE282FF, 0xAA3CFF, 0x7814E6),
		even(0x5A0A96, 0x3C006E),
		{ 0x1E0032, 0x28003C }
	),
	gray = button(
		even(0xE6EAF0, 0xBEC4CE, 0x96A0B0),
		even(0x5A626E, 0x3C424C),
		{ 0x1E2228, 0x282C34 }
	),
	orange = button(
		ramp({ 0, 0xFEE082, 0.2, 0xFCC861, 0.42, 0xF1BC5C, 0.66, 0xE9AE50, 1, 0xFB9030 }),
		even(0xB77A08, 0x7A4600),
		{ 0x4D2900, 0x2F2A0A, 0xFAB43C, 0xFCE79A }
	),
	close = button(
		ramp({ 0, 0xF96AAC, 0.28, 0xF85A97, 0.55, 0xF7477C, 0.8, 0xF62C58, 1, 0xF50F22 }),
		even(0x8A0A10, 0x5A0404),
		{ 0x3C0A1C, 0x14060A, 0xFF5A62, 0xF7A0CB }
	),
	robux = button(
		ramp({ 0, 0xD93CEC, 0.35, 0xC22CE8, 0.7, 0x9C1ADF, 1, 0x7414CB }),
		even(0x6A148C, 0x2C003C),
		{ 0x2A0731, 0x28003C, 0xF0B2EA, 0xEAA6F4 }
	),
	cash = button(
		ramp({ 0, 0xEEFB3A, 0.35, 0xC6FB20, 0.7, 0x92F716, 1, 0x62EC12 }),
		even(0x3FA40A, 0x1C6206),
		{ 0x2B3400, 0x14170D, 0xB4FB70, 0xF8FB9E }
	),
}
frozen(BUTTON_THEMES)

-- The ladder of rarities: the gradient of the rarity's name and the one of its panel.
local RARITIES: { [string]: Rarity } = {
	Common = rarity(1, even(0xD9D7E3, 0xADA6B4), even(0xECEEF2, 0xC6C8D0, 0xA0A3AC)),
	Uncommon = rarity(2, even(0xC4F79A, 0x43C22E), even(0xB0FF70, 0x68E22A, 0x3ABE14)),
	Rare = rarity(3, even(0x84CAE8, 0x3D8EE0), even(0x7EDAFF, 0x34A6FF, 0x1476F0)),
	Epic = rarity(4, even(0xE2B0FF, 0x9A3EF0), even(0xDE92FF, 0xAC48FF, 0x801EEC)),
	Legendary = rarity(5, even(0xFFE27A, 0xF5A215), even(0xFFEC60, 0xFFB61E, 0xFA800A)),
	Mythic = rarity(6, even(0xFF9AB0, 0xEE2F57), even(0xFF7C9A, 0xFF2A5C, 0xE20A34)),
	Divine = rarity(7, even(0xA8FFF0, 0x17C4B0), even(0xB0FFF0, 0x3EE6D4, 0x14BCB2)),
	Cosmic = rarity(8, even(0xCDBCFF, 0x6A45F5), even(0x7662B6, 0x402C80, 0x20144A)),
}
frozen(RARITIES)

-- The headers of the windows. `image` is what shows under the header texture of Assets.
local HEADERS: { [string]: ColorSequence } = {
	blue = even(0x7CD6FF, 0x3AA6FF, 0x1A70EE),
	purple = even(0xCE78FF, 0x963CF0, 0x691EC8),
	gold = even(0xFFDE50, 0xFFAA1E, 0xF5780A),
	pink = even(0xFF64B4, 0xFF286E, 0xE1143C),
	green = even(0xB2FF58, 0x66DE28, 0x34B012),
	image = even(0xFF64B4, 0xFF286E, 0xE1143C),
}
frozen(HEADERS)

-- The fill of a progress bar. A bar that asks for attention pulses.
local TONES: { [string]: Tone } = {
	calm = frozen({ Fill = even(0x8FE3FC, 0x1F8EF5), Pulses = false }),
	warn = frozen({ Fill = even(0xFFD228, 0xFF7800), Pulses = true }),
	danger = frozen({ Fill = even(0xFF5260, 0xDE0A22), Pulses = true }),
}
frozen(TONES)

-- The pill of the weight mark over a sleeping beast: green reaches home asleep, yellow just in
-- time, red wakes up on the way.
local MARKS: { [string]: ColorSequence } = {
	reach = even(0xB2FF58, 0x66DE28, 0x34B012),
	tight = even(0xFFF082, 0xFFCE32, 0xFFA000),
	heavy = even(0xFF7C8A, 0xFF2A4C, 0xDE0A22),
	-- Off the scale from green to red: it says nothing of the weight.
	heard = even(0xD6A8FF, 0x9A4DFF, 0x6A22D2),
}
frozen(MARKS)

-- The sticker of each size of a beast, by the size: warm for a large one, cold for a small one, and
-- neither like a rarity or a mutation.
local SIZE_TAGS: { [string]: ColorSequence } = {
	Large = even(0xFF9A5A, 0xFF5A2A, 0xD8340E),
	Small = even(0x8CF2F0, 0x2CC4D8, 0x0E8CB0),
}
frozen(SIZE_TAGS)

-- A short sentence that says that something is missing, or that all is there.
local NOTES: { [string]: ColorSequence } = {
	bad = even(0xFFC2C8, 0xFF7886),
	good = even(0xDCFFB0, 0x8CF24A),
}
frozen(NOTES)

-- The heading of what a rebirth takes and of what stays.
local LISTS: { [string]: ColorSequence } = {
	Lose = even(0xFF6A7C, 0xC81430),
	Keep = even(0x7CE066, 0x1E8E34),
}
frozen(LISTS)

local TOASTS: { [string]: ColorSequence } = {
	info = even(0x5AAAFF, 0x1E5AE6),
	good = even(0x78E66E, 0x1E963C),
	bad = even(0xFF5260, 0xDE0A22),
	-- How something is done: no error.
	tip = even(0x5AAAFF, 0x1E5AE6),
}
frozen(TOASTS)

local Colors = frozen({
	White = hex(0xFFFFFF),
	Black = hex(0x000000),
	-- A value that changes inside a sentence, and the ring of the gamepad focus.
	Highlight = hex(0xFFD23F),
	TextDisabled = hex(0xD6D6E0),
	-- The fill of a label: white that cools towards the bottom.
	TextFill = even(0xFFFFFF, 0xDCEBF5),
	-- Text outlines: generic, on a slot and on the title of a window.
	StrokeDark = hex(0x0C141A),
	StrokeSlot = hex(0x0A0806),
	StrokeTitle = hex(0x0A1628),
	-- The body of a window: night blue that darkens downwards. Nothing shows through it, or the world and
	-- the HUD would mix with what is written on it.
	WindowBody = even(0x2F4870, 0x141F38),
	BodyStroke = hex(0x020403),
	HeaderBase = hex(0x070505),
	Slot = hex(0x0C1424),
	SlotStroke = hex(0x040302),
	SlotLine = hex(0xA9C8EE),
	Selection = hex(0xB4FF19),
	-- The recessed track of a progress bar.
	Track = hex(0x0E161A),
	TrackStroke = hex(0x080C0E),
	TrackLine = hex(0x4B7D91),
	-- The tile an icon shows while its image is not uploaded.
	IconTile = even(0x6E8CA5, 0x2A3644),
	Headers = HEADERS,
	Tones = TONES,
	Marks = MARKS,
	Toasts = TOASTS,
	SizeTags = SIZE_TAGS,
	Notes = NOTES,
	Lists = LISTS,
})

return frozen({
	Colors = Colors,
	ButtonThemes = BUTTON_THEMES,
	Rarities = RARITIES,
})
