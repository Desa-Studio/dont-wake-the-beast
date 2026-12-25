--!strict
-- DeviceScreens: the screens of the devices the specs mount App on (Device), and what Roblox puts on them.

-- `top`: px the bar of Roblox takes, 59 on every screen. `side`: px of notch at each side.
-- `touch`: the thumbstick and the jump button of Roblox, in real px of the useful area; none on the PC.
export type Screen = {
	read size: Vector2,
	read top: number,
	read side: number,
	read touch: { Rect },
	-- Where Roblox's list of players is, in the same px, on a screen where it starts open.
	read list: Rect?,
}

local BAR = 59
-- Measured in Studio with the Device Simulator: iPhone 7, iPhone 13 and iPad of sixth generation. `Small` is
-- an old Android, the smallest phone, with the controls of Roblox as far from the edges as on the first.
local SCREENS: { [string]: Screen } = {
	Small = {
		size = Vector2.new(640, 360),
		top = BAR,
		side = 0,
		touch = { Rect.new(29, 208, 103, 282), Rect.new(544, 211, 614, 281) },
	},
	Phone = {
		size = Vector2.new(667, 375),
		top = BAR,
		side = 0,
		touch = { Rect.new(29, 223, 103, 297), Rect.new(571, 226, 641, 296) },
	},
	Notch = {
		size = Vector2.new(844, 390),
		top = BAR,
		side = 47,
		touch = { Rect.new(29, 237, 103, 311), Rect.new(654, 240, 724, 310) },
	},
	Tablet = {
		size = Vector2.new(1024, 768),
		top = BAR,
		side = 0,
		touch = { Rect.new(58, 524, 206, 672), Rect.new(853, 500, 973, 620) },
	},
	Desktop = {
		size = Vector2.new(1920, 1080),
		top = BAR,
		side = 0,
		touch = {},
		-- With two stats and the eight players of a full server.
		list = Rect.new(1592, 0, 1920, 212),
	},
}

return table.freeze(SCREENS)
