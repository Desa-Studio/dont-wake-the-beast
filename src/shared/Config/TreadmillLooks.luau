--!strict
-- TreadmillLooks: how the treadmill of each level looks, from level 0 to 10 (spec, "Caminadora"):
-- blocks with neon accents (decision D17). Starting values of plan-s4.md, waiting for approval.

-- The look of one level: the colour of its frame and rails, the colour of its neon, how many neon
-- stripes go round its frame and how tall its rails stand above the frame.
export type TreadmillLook = {
	read Frame: Color3,
	read Accent: Color3,
	read Stripes: number,
	read RailHeight: number,
}

export type TreadmillLooksConfig = {
	read Levels: { TreadmillLook }, -- Levels[level + 1]
	-- The colour of the belt, the same on every level.
	read BeltColor: Color3,
	-- Studs per second the marks of a belt run on the client while somebody trains on it.
	read BeltSpeed: number,
}

local function look(
	frame: Color3,
	accent: Color3,
	stripes: number,
	railHeight: number
): TreadmillLook
	return table.freeze({
		Frame = frame,
		Accent = accent,
		Stripes = stripes,
		RailHeight = railHeight,
	})
end

local rgb = Color3.fromRGB

local TreadmillLooks: TreadmillLooksConfig = table.freeze({
	Levels = table.freeze({
		look(rgb(90, 90, 100), rgb(120, 200, 255), 0, 2),
		look(rgb(70, 110, 170), rgb(80, 220, 255), 1, 2.2),
		look(rgb(60, 150, 110), rgb(90, 255, 160), 1, 2.4),
		look(rgb(160, 120, 60), rgb(255, 200, 60), 2, 2.6),
		look(rgb(150, 60, 60), rgb(255, 90, 90), 2, 2.8),
		look(rgb(120, 60, 160), rgb(200, 110, 255), 3, 3),
		look(rgb(40, 40, 50), rgb(255, 60, 200), 3, 3.2),
		look(rgb(30, 60, 90), rgb(60, 255, 255), 4, 3.4),
		look(rgb(200, 200, 210), rgb(255, 255, 120), 4, 3.6),
		look(rgb(20, 20, 20), rgb(255, 140, 0), 5, 3.8),
		look(rgb(255, 215, 0), rgb(255, 255, 255), 6, 4),
	}),
	BeltColor = rgb(35, 35, 40),
	BeltSpeed = 8,
})

return TreadmillLooks
