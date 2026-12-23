--!strict
-- Scenery: what moves in the map without being part of the game (spec 003, T033): the giants that
-- breathe, what floats in the air of each stage and the auroras of Frost. Only the clients see it
-- (Controllers/SceneryView), and it goes off with the setting of the effects.

-- What floats in the air of a stage, round the player.
export type Air = {
	read Colors: ColorSequence,
	read Size: number,
	-- How many appear per second, how long they last and how fast they go, in studs per second.
	read Rate: number,
	read Life: number,
	read Speed: number,
	-- Which way they are taken: down as snow, up as embers.
	read Pull: Vector3,
	-- From 0, lit by the sun, to 1, a light of its own.
	read Glow: number,
}

-- The butterflies of the stages with flowers.
export type Butterflies = {
	read Count: number,
	read Colors: { Color3 },
	read Stages: { [string]: boolean },
}

-- A ribbon of light in the sky, from one end to the other.
export type Aurora = {
	read From: Vector3,
	read To: Vector3,
	read Width: number,
	read Colors: ColorSequence,
}

export type SceneryConfig = {
	-- The pieces that breathe: how much taller they get, as a share, and the seconds of a breath. The
	-- pieces of one giant have the same row, or they would come apart.
	read Breath: { [string]: { read Rise: number, read Seconds: number } },
	-- A giant farther than this does not move, in studs.
	read BreathReach: number,
	read Airs: { [string]: Air },
	-- The low mist of a stage, by the ground.
	read Mists: { [string]: Air },
	read Butterflies: Butterflies,
	read Auroras: { [string]: { Aurora } },
}

local RGB = Color3.fromRGB

local function fade(first: Color3, last: Color3): ColorSequence
	return ColorSequence.new(first, last)
end

local function breath(rise: number, seconds: number): { read Rise: number, read Seconds: number }
	return table.freeze({ Rise = rise, Seconds = seconds })
end

local BREATH: { [string]: { read Rise: number, read Seconds: number } } = {
	Tortoise = breath(0.012, 6),
	Bull = breath(0.02, 4.5),
	CrocodileHead = breath(0.016, 5.5),
	CrocodileBody = breath(0.016, 5.5),
	DragonHead = breath(0.014, 6),
	DragonBody = breath(0.014, 6),
	DragonWing = breath(0.014, 6),
	PolarBear = breath(0.022, 5),
	Salamander = breath(0.024, 5),
}
table.freeze(BREATH)

local AIRS: { [string]: Air } = {
	-- Pollen in the sun.
	Meadow = table.freeze({
		Colors = fade(RGB(255, 250, 210), RGB(255, 226, 130)),
		Size = 0.28,
		Rate = 10,
		Life = 7,
		Speed = 1.2,
		Pull = Vector3.new(0.3, 0.05, 0),
		Glow = 0.4,
	}),
	-- Fireflies.
	Swamp = table.freeze({
		Colors = fade(RGB(214, 255, 120), RGB(90, 255, 214)),
		Size = 0.42,
		Rate = 12,
		Life = 6,
		Speed = 1.6,
		Pull = Vector3.new(0, 0.12, 0),
		Glow = 1,
	}),
	-- Golden dust.
	Canyon = table.freeze({
		Colors = fade(RGB(255, 220, 150), RGB(236, 170, 96)),
		Size = 0.24,
		Rate = 14,
		Life = 6,
		Speed = 2.4,
		Pull = Vector3.new(0.9, 0.05, 0),
		Glow = 0.5,
	}),
	-- Slow flakes.
	Frost = table.freeze({
		Colors = fade(RGB(255, 255, 255), RGB(214, 232, 255)),
		Size = 0.36,
		Rate = 26,
		Life = 9,
		Speed = 1,
		Pull = Vector3.new(0.15, -0.45, 0),
		Glow = 0.6,
	}),
	-- Embers.
	Volcano = table.freeze({
		Colors = fade(RGB(255, 190, 80), RGB(255, 84, 30)),
		Size = 0.34,
		Rate = 18,
		Life = 6,
		Speed = 2,
		Pull = Vector3.new(0.2, 0.6, 0),
		Glow = 1,
	}),
}
table.freeze(AIRS)

local MISTS: { [string]: Air } = {
	Swamp = table.freeze({
		Colors = fade(RGB(206, 240, 218), RGB(170, 220, 206)),
		Size = 16,
		Rate = 5,
		Life = 9,
		Speed = 1.5,
		Pull = Vector3.zero,
		Glow = 0.1,
	}),
}
table.freeze(MISTS)

local BUTTERFLIES: Butterflies = table.freeze({
	Count = 9,
	Colors = { RGB(255, 170, 40), RGB(120, 200, 255), RGB(255, 130, 190), RGB(255, 244, 150) },
	Stages = { Meadow = true },
})
table.freeze(BUTTERFLIES.Colors)
table.freeze(BUTTERFLIES.Stages)

local GREEN, TEAL, VIOLET = RGB(96, 255, 170), RGB(80, 220, 255), RGB(176, 120, 255)

local function ribbon(
	from: Vector3,
	to: Vector3,
	width: number,
	first: Color3,
	last: Color3
): Aurora
	return table.freeze({ From = from, To = to, Width = width, Colors = fade(first, last) })
end

local AURORAS: { [string]: { Aurora } } = {
	Frost = {
		ribbon(Vector3.new(-330, 170, -1420), Vector3.new(230, 215, -1700), 90, GREEN, TEAL),
		ribbon(Vector3.new(-210, 225, -1500), Vector3.new(350, 185, -1640), 70, TEAL, VIOLET),
		ribbon(Vector3.new(330, 180, -1240), Vector3.new(-260, 230, -1330), 80, VIOLET, GREEN),
	},
}
table.freeze(AURORAS.Frost)
table.freeze(AURORAS)

local Scenery: SceneryConfig = table.freeze({
	Breath = BREATH,
	BreathReach = 420,
	Airs = AIRS,
	Mists = MISTS,
	Butterflies = BUTTERFLIES,
	Auroras = AURORAS,
})

return Scenery
