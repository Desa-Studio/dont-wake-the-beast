--!strict
-- ThemeStands: how the stands of the player's plot look: a wooden sign with a panel of the color of its
-- window and a circle on the ground. It is a part of Theme, which hands it on as Theme.Stands. Studs for
-- what is in the world; px for what is written on it, `Pixels` to a stud.

local frozen = table.freeze

local function hex(code: number): Color3
	return Color3.fromHex(string.format("%06X", code))
end

return frozen({
	-- What is written on a sign and drawn on the ground.
	Pixels = 50,
	-- Farther than this nobody can read it, and it is not drawn.
	Reach = 90,
	-- The board, its middle `Height` studs up, over two posts, with a cap of darker wood; the panel stands
	-- out of it, `Edge` studs smaller at each side.
	Board = frozen({
		Size = Vector3.new(5.4, 4, 0.5),
		Height = 4.4,
		Edge = 0.25,
		Post = Vector3.new(0.6, 6.4, 0.6),
		PostAt = 2,
		Behind = 0.45,
		Cap = Vector3.new(6, 0.5, 0.9),
		Wood = hex(0x9A6238),
		DarkWood = hex(0x6B4023),
	}),
	-- The panel, 245 x 175 px: the header with the name, two lines and, at the bottom, what it costs.
	Panel = frozen({
		Header = 50,
		Icon = 50,
		BackIcon = 104,
		Tilt = -8,
		Title = 34,
		Name = frozen({ Top = 54, Height = 34, Size = 29 }),
		Change = frozen({ Top = 87, Height = 32, Size = 27 }),
		Cost = frozen({ Top = 125, Height = 44, Gap = 6, Icon = 34, Size = 27, Corner = 6 }),
		Padding = 8,
		Stroke = 3,
		Corner = 6,
	}),
	-- The icon that floats over the sign, `Bob` studs up and down. From nearer than `Nearest` studs it
	-- grows no more.
	Icon = frozen({ Size = 2.5, Lift = 4.1, Bob = 0.22, BobSpeed = 2.2, Reach = 70, Nearest = 24 }),
	-- The circle: a ring `Stroke` px thick in the color of the window over a dark edge, and a disc that
	-- fills it while the player stands there, at `FillSpeed` shares of the way per second when it empties.
	Ring = frozen({
		Height = 0.32,
		Thick = 0.08,
		Stroke = 15,
		Edge = 25,
		Inset = 14,
		Fade = 0.72,
		Fill = 0.25,
		Rest = 0.42,
		Icon = 96,
		IconFade = 0.15,
		FillSpeed = 9,
		Dark = hex(0x15202B),
	}),
	-- The themes of the chip of a cost: what the player can pay and what not yet.
	Met = "cash",
	Missing = "gray",
})
