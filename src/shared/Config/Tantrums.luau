--!strict
-- Tantrums: how each species throws its tantrum when it gets away awake, and what one in somebody's arms, or
-- one that heard somebody run, lets see before that (spec 007, A1). Only a drawing: nothing here changes a
-- place, a time or a rule of the server. Angles in degrees, lengths in studs, times in seconds.

-- Stamping its feet, short charges, belly flops, swings of the tail, blows from up on its hind legs,
-- beating its wings, spinning like a top and roaring.
export type Kind = "Stomp" | "Ram" | "Flop" | "Swipe" | "Pound" | "Flap" | "Spin" | "Roar"

-- When it hits the ground, as a share of the tantrum, and how much dust that raises.
export type Beat = { read At: number, read Dust: number }

export type KindLook = { read Seconds: number, read Beats: { Beat } }

export type UnrestLook = {
	-- At or under these values of the bar it moves an ear, opens an eye and struggles.
	read EarAt: number,
	read EyeAt: number,
	read StruggleAt: number,
	-- How often it flicks an ear, for how long and how far.
	read EarEvery: number,
	read EarSeconds: number,
	read EarTurn: number,
	-- A body of one piece has no ear to move: it winces this much.
	read Wince: number,
	-- How often it growls, for how long, and how far that shakes it to each side and how fast.
	read GrowlEvery: number,
	read GrowlSeconds: number,
	read GrowlTurn: number,
	read GrowlsPerSecond: number,
	-- How far it throws itself about while it struggles, and how fast.
	read StruggleTurn: number,
	read StruggleStuds: number,
	read StrugglesPerSecond: number,
	-- How long an eye takes to open, how much of it is open when it is half open, and its look, wide open.
	read EyeSeconds: number,
	read HalfOpen: number,
	read EyeSize: Vector3,
	read EyeColor: Color3,
	-- How far the head, or a body of one piece, turns to who woke it, and how long that takes.
	read HeadTurn: number,
	read BodyTurn: number,
	read TurnSeconds: number,
}

-- What the feet of a beast raise from the ground each time they hit it, and what it blows meanwhile.
export type DustLook = {
	read Texture: string,
	-- How much a blow of 1 throws.
	read Burst: number,
	read Color: ColorSequence,
	read Size: NumberSequence,
	read Lifetime: NumberRange,
	read Speed: NumberRange,
	read Spread: number,
	read Drag: number,
	read Acceleration: Vector3,
	read Spin: NumberRange,
	-- How many puffs of steam it blows per second.
	read SteamRate: number,
}

-- Where the eye that is up is on a creature that lies asleep, from its origin, and which way it looks.
export type Eye = { read At: Vector3, read Out: Vector3, read Ahead: Vector3 }

export type TantrumsConfig = {
	read Kinds: { [Kind]: KindLook },
	read Species: { [string]: Kind },
	-- The one of a species that is not in the list.
	read Default: Kind,
	-- A Legendary lasts this long, and is this much bigger.
	read LegendarySeconds: number,
	read LegendaryPower: number,
	-- How much of it who asked Roblox for less motion sees.
	read LessMotion: number,
	-- How many show at once: any other shakes.
	read MaxShown: number,
	-- The server has it run after a second: until it is done the drawing stays back, never farther than
	-- this, and then it is on its body in so long.
	read LeashStuds: number,
	read CatchUpSeconds: number,
	read Dust: DustLook,
	read Unrest: UnrestLook,
	read Eyes: { [string]: Eye },
}

local function beats(list: { { number } }): { Beat }
	local made: { Beat } = {}
	for index, beat in list do
		made[index] = table.freeze({ At = beat[1], Dust = beat[2] })
	end
	return table.freeze(made)
end

local function kind(seconds: number, list: { { number } }): KindLook
	return table.freeze({ Seconds = seconds, Beats = beats(list) })
end

local KINDS: { [Kind]: KindLook } = {
	Stomp = kind(1.5, { { 0.25, 0.6 }, { 0.5, 0.7 }, { 0.75, 0.8 }, { 1, 1 } }),
	Ram = kind(1.4, { { 0.325, 0.8 }, { 0.825, 1 } }),
	Flop = kind(1.4, { { 0.5, 1 }, { 1, 1.2 } }),
	Swipe = kind(1.4, { { 0.2, 0.6 }, { 0.5, 0.8 }, { 0.8, 0.8 } }),
	Pound = kind(1.6, { { 0.3, 0.4 }, { 0.5, 0.4 }, { 0.7, 0.4 }, { 0.95, 1.2 } }),
	Flap = kind(1.6, { { 0.15, 0.9 }, { 0.5, 0.4 }, { 0.95, 1 } }),
	Spin = kind(1.4, { { 0.25, 0.6 }, { 0.5, 0.8 }, { 0.75, 0.6 } }),
	Roar = kind(1.6, { { 0.3, 1 }, { 0.5, 0.5 }, { 0.7, 0.5 } }),
}
table.freeze(KINDS)

-- By its body and its idea, and never two alike in a biome.
local SPECIES: { [string]: Kind } = {
	meadow_common = "Spin",
	meadow_uncommon = "Stomp",
	meadow_rare = "Ram",
	meadow_epic = "Roar",
	meadow_legendary = "Flap",
	swamp_common = "Flop",
	swamp_uncommon = "Stomp",
	swamp_rare = "Spin",
	swamp_epic = "Swipe",
	swamp_legendary = "Roar",
	canyon_common = "Spin",
	canyon_uncommon = "Swipe",
	canyon_rare = "Pound",
	canyon_epic = "Ram",
	canyon_legendary = "Stomp",
	frost_common = "Flop",
	frost_uncommon = "Roar",
	frost_rare = "Stomp",
	frost_epic = "Flap",
	frost_legendary = "Ram",
	volcano_common = "Spin",
	volcano_uncommon = "Stomp",
	volcano_rare = "Ram",
	volcano_epic = "Swipe",
	volcano_legendary = "Pound",
}
table.freeze(SPECIES)

local function eye(at: Vector3, out: Vector3, ahead: Vector3): Eye
	return table.freeze({ At = at, Out = out, Ahead = ahead })
end

-- Worked out from the fiche of each creature, with its joints as they are in its sleep. It is the
-- highest eye with none of its own body in front of it; of the hydra, the one of its middle head. The one
-- in the shell sleeps with both inside, and opens one on its visor, where its mouth lets it see out.
local EYES: { [string]: Eye } = {
	meadow_common = eye(
		Vector3.new(0.993, 0.886, -0.48),
		Vector3.new(-0.42, 0.83, 0.38),
		Vector3.new(0.43, -0.19, 0.88)
	),
	meadow_uncommon = eye(
		Vector3.new(1.001, 0.814, -0.939),
		Vector3.new(-0.31, 0.31, 0.9),
		Vector3.new(0.81, -0.41, 0.42)
	),
	meadow_rare = eye(
		Vector3.new(0.61, 0.973, -2.116),
		Vector3.new(0.98, 0.15, 0.11),
		Vector3.new(0.08, 0.22, -0.97)
	),
	meadow_epic = eye(
		Vector3.new(0.806, 1.47, -3.297),
		Vector3.new(0.99, 0.07, 0.08),
		Vector3.new(0.08, 0.07, -0.99)
	),
	meadow_legendary = eye(
		Vector3.new(2.925, 3.219, -0.244),
		Vector3.new(0.99, -0.05, -0.14),
		Vector3.new(0.14, 0.01, 0.99)
	),
	swamp_common = eye(
		Vector3.new(0.087, 1.342, -2.012),
		Vector3.new(0.4, 0.91, 0.07),
		Vector3.new(0.58, -0.19, -0.79)
	),
	swamp_uncommon = eye(
		Vector3.new(1.08, 1.874, -1.558),
		Vector3.new(1, 0, 0),
		Vector3.new(0, -0.1, -0.99)
	),
	swamp_rare = eye(Vector3.new(0.66, 0.96, -2.71), Vector3.new(1, 0, 0), Vector3.new(0, 0, -1)),
	swamp_epic = eye(
		Vector3.new(-1.15, 1.412, -3.757),
		Vector3.new(-0.97, 0.01, 0.24),
		Vector3.new(-0.24, 0, -0.97)
	),
	swamp_legendary = eye(
		Vector3.new(-1.84, 1.628, -6.791),
		Vector3.new(0.41, 0, -0.91),
		Vector3.new(-0.9, 0.18, -0.4)
	),
	canyon_common = eye(
		Vector3.new(-0.798, 0.539, -0.464),
		Vector3.new(-1, 0.09, 0),
		Vector3.new(-0.08, -0.95, 0.31)
	),
	canyon_uncommon = eye(
		Vector3.new(0.753, 0.932, -2.435),
		Vector3.new(0.97, 0, 0.24),
		Vector3.new(0.24, 0.14, -0.96)
	),
	canyon_rare = eye(
		Vector3.new(0.826, 1.649, -3.101),
		Vector3.new(0.94, 0.25, 0.24),
		Vector3.new(0.28, -0.11, -0.96)
	),
	canyon_epic = eye(
		Vector3.new(1.092, 1.377, -3.797),
		Vector3.new(0.99, 0.08, 0.15),
		Vector3.new(0.13, 0.22, -0.97)
	),
	canyon_legendary = eye(
		Vector3.new(0.3, 2.3, -2.45),
		Vector3.new(0.12, 0.42, -0.9),
		Vector3.new(-0.99, 0.05, -0.11)
	),
	frost_common = eye(
		Vector3.new(0.054, 0.908, -3.173),
		Vector3.new(0.81, 0.58, 0.13),
		Vector3.new(0.18, -0.04, -0.98)
	),
	frost_uncommon = eye(
		Vector3.new(0.08, 2.09, -3.458),
		Vector3.new(0.93, 0, -0.35),
		Vector3.new(-0.27, 0.65, -0.71)
	),
	frost_rare = eye(
		Vector3.new(0.731, 1.034, -2.667),
		Vector3.new(0.98, 0.07, 0.19),
		Vector3.new(0.16, 0.35, -0.92)
	),
	frost_epic = eye(
		Vector3.new(1, 1.893, -3.492),
		Vector3.new(0.97, 0.04, 0.22),
		Vector3.new(0.21, 0.18, -0.96)
	),
	frost_legendary = eye(
		Vector3.new(-4.321, 2.724, -1.056),
		Vector3.new(-0.3, 0.86, -0.42),
		Vector3.new(-0.88, -0.08, 0.47)
	),
	volcano_common = eye(
		Vector3.new(1.004, 0.817, -0.302),
		Vector3.new(0.89, -0.08, -0.45),
		Vector3.new(0.39, -0.39, 0.83)
	),
	volcano_uncommon = eye(
		Vector3.new(-0.037, 0.631, -3.453),
		Vector3.new(-0.99, 0.02, -0.12),
		Vector3.new(0.12, -0.04, -0.99)
	),
	volcano_rare = eye(
		Vector3.new(0.857, 1.364, -3.243),
		Vector3.new(0.99, 0.03, 0.12),
		Vector3.new(0.12, 0.11, -0.99)
	),
	volcano_epic = eye(
		Vector3.new(0.672, 1.243, -4.555),
		Vector3.new(0.99, 0.07, 0.16),
		Vector3.new(0.16, -0.06, -0.99)
	),
	volcano_legendary = eye(
		Vector3.new(0.921, 2.479, -5.193),
		Vector3.new(0.61, 0.78, 0.13),
		Vector3.new(0.29, -0.06, -0.96)
	),
}
table.freeze(EYES)

local Tantrums: TantrumsConfig = table.freeze({
	Kinds = KINDS,
	Species = SPECIES,
	Default = "Stomp" :: Kind,
	LegendarySeconds = 2,
	LegendaryPower = 1.3,
	LessMotion = 0.5,
	MaxShown = 3,
	LeashStuds = 4,
	CatchUpSeconds = 0.4,
	Dust = table.freeze({
		Texture = "rbxasset://textures/particles/SquareParticle.png",
		Burst = 9,
		Color = ColorSequence.new(Color3.fromRGB(226, 208, 172), Color3.fromRGB(122, 98, 70)),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.3, 1.1),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(12, 20),
		-- All around, but hugging the ground.
		Spread = 80,
		Drag = 5,
		Acceleration = Vector3.new(0, -14, 0),
		Spin = NumberRange.new(-180, 180),
		SteamRate = 14,
	}),
	Unrest = table.freeze({
		EarAt = 50,
		EyeAt = 25,
		StruggleAt = 10,
		EarEvery = 2.6,
		EarSeconds = 0.45,
		EarTurn = 38,
		Wince = 5,
		GrowlEvery = 2.2,
		GrowlSeconds = 0.6,
		GrowlTurn = 7,
		GrowlsPerSecond = 13,
		StruggleTurn = 15,
		StruggleStuds = 0.22,
		StrugglesPerSecond = 3.2,
		EyeSeconds = 0.25,
		HalfOpen = 0.5,
		EyeSize = Vector3.new(0.42, 0.28, 0.1),
		EyeColor = Color3.fromRGB(255, 214, 64),
		HeadTurn = 50,
		BodyTurn = 14,
		TurnSeconds = 0.3,
	}),
	Eyes = EYES,
})

return Tantrums
