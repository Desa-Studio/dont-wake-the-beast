--!strict
-- ThemePeddler: the window of the night peddler (spec 009, K): three cards, one per shelf, as those of the pen
-- (ThemeWindows.Beast), and how long he stays on a pill in the header. Pixels on the reference screen.

local frozen = table.freeze

-- A gradient of colors (0xRRGGBB), top to bottom, evenly spread.
local function even(...: number): ColorSequence
	local colors, points = { ... }, {}
	for index, color in colors do
		local at = (index - 1) / (#colors - 1)
		local value = Color3.fromHex(string.format("%06X", color))
		table.insert(points, ColorSequenceKeypoint.new(at, value))
	end
	return ColorSequence.new(points)
end

-- The face of the card of the goods that are no beast, and their icon.
export type GoodsLook = { read Face: ColorSequence, read Icon: string }

local GOODS: { [string]: GoodsLook } = {
	Drink = frozen({ Face = even(0xFFD84A, 0xFF9E1C, 0xD8660A), Icon = "EnergyDrink" }),
	Speed = frozen({ Face = even(0x7CD6FF, 0x2F92F2, 0x1A56BE), Icon = "Speed" }),
	Chance = frozen({ Face = even(0xFF9AC8, 0xF2508E, 0xB01E60), Icon = "SecondChance" }),
}
frozen(GOODS)

return frozen({
	Goods = GOODS,
	-- The pill of the time, `Right` px from the edge of the header: at the left of the X. His name ends `Gap` px
	-- before it: the outline of its letters sticks out.
	Time = frozen({ Size = Vector2.new(170, 46), Right = 82, Gap = 12 }),
	-- The picture of the goods that are no beast, as a share of the room a beast gets, over rays that turn.
	Picture = 0.86,
	PictureSize = 120,
	Rays = 1.5,
	RaysFade = 0.45,
	-- What the picture of a thing that was taken is dimmed by.
	SoldFade = 0.5,
})
