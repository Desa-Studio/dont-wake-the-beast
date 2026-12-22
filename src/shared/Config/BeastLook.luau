--!strict
-- BeastLook: how the client draws a beast, in studs: its blocks around the server's body, the
-- look of each species and of each mutation, the Zzz over a sleeping one, where it sits in its
-- carrier's arms and how it moves and shows on the trip.

-- One block of the drawing. `Offset` is from the center of the server's body. Without a
-- `Material` the block takes the one of the whole look.
export type Block = {
	read Name: string,
	read Size: Vector3,
	read Offset: Vector3,
	read Color: Color3,
	read Material: Enum.Material?,
}

-- The look of one species: its blocks, with at least one in neon `Accent`.
export type SpeciesLook = { read Blocks: { Block }, read Accent: Color3 }

-- The look of a mutation: the color its neon takes (decision D67).
export type MutationLook = { read Accent: Color3 }

-- The neon band round the body of a beast with a mutation: how far it stands out of the body on
-- each side and how wide it is along the body.
export type MutationBand = { read Thickness: number, read Width: number }

export type BeastLookConfig = {
	-- The look of a species that has no entry in `Species`.
	read Blocks: { Block },
	read Species: { [string]: SpeciesLook },
	-- A beast with a mutation paints every neon block of its look in the mutation's accent and
	-- wears a band of it round its body, so that it stands out even when its species' accent is
	-- close to the mutation's.
	read Mutations: { [string]: MutationLook },
	read MutationBand: MutationBand,
	read Material: Enum.Material,
	-- How close to the camera a sleeping beast shows its Zzz.
	read ZzzDistance: number,
	-- How far above the body the Zzz floats, and its size.
	read ZzzLift: number,
	read ZzzSize: Vector2,
	read ZzzFont: Font,
	read ZzzColor: Color3,
	read ZzzStroke: Color3,
	read ZzzStrokeThickness: number,
	-- How often the client looks again at which beasts snore and which one is in reach.
	read ViewCheckSeconds: number,
	-- Where a carried beast sits, from its carrier's root part: up at the chest, in front.
	read CarryOffset: Vector3,
	-- How far a new place of a loose beast may be for its drawing to glide there: farther than a
	-- running beast gets between two of them, it was put down somewhere else.
	read GlideStuds: number,
	-- A restless beast in somebody's arms writhes: it turns up to `WritheDegrees` either way, its
	-- wobble moving on at `WritheSpeed` radians per second.
	read WritheDegrees: number,
	read WritheSpeed: number,
	-- A bump shakes the camera of the carrier for `ShakeSeconds`, by up to `ShakeStuds`, fading
	-- out; a beast in a tantrum shakes the same way. The jitter turns at `ShakeSpeed` radians per
	-- second.
	read ShakeSeconds: number,
	read ShakeStuds: number,
	read ShakeSpeed: number,
	-- How long a beast that gets away awake throws its tantrum, and the puffs it throws then.
	read TantrumSeconds: number,
	read TantrumRate: number,
	read TantrumLifetime: number,
	read TantrumSpeed: number,
	read TantrumSize: number,
	-- Degrees either way off straight up that the puffs fly; 180 throws them all around.
	read TantrumSpread: number,
	read TantrumColor: Color3,
	-- How close to the camera another player's beast must get away for its tantrum to be heard;
	-- the player always hears the one they lost.
	read TantrumHearDistance: number,
	-- How far above a loose beast its beacon floats, how it bobs there, its size on screen in px
	-- and its color, also the glow of the beast it marks.
	read BeaconHeight: number,
	read BeaconBobStuds: number,
	read BeaconBobSpeed: number,
	read BeaconSize: Vector2,
	read BeaconColor: Color3,
	read BeaconFill: number,
}

-- A block of a species look.
local function block(name: string, size: Vector3, offset: Vector3, color: Color3): Block
	return table.freeze({ Name = name, Size = size, Offset = offset, Color = color })
end

-- The neon block of a species look, in its accent.
local function glow(name: string, size: Vector3, offset: Vector3, accent: Color3): Block
	return table.freeze({
		Name = name,
		Size = size,
		Offset = offset,
		Color = accent,
		Material = Enum.Material.Neon,
	})
end

local function look(blocks: { Block }, accent: Color3): SpeciesLook
	table.freeze(blocks)
	return table.freeze({ Blocks = blocks, Accent = accent })
end

local GREEN = Color3.fromRGB(126, 196, 98)
local DARK = Color3.fromRGB(78, 140, 64)
local PINK = Color3.fromRGB(240, 170, 170)

local Blocks: { Block } = {
	table.freeze({
		Name = "Torso",
		Size = Vector3.new(3, 2, 4),
		Offset = Vector3.zero,
		Color = GREEN,
	}),
	table.freeze({
		Name = "Head",
		Size = Vector3.new(2.2, 2, 2),
		Offset = Vector3.new(0, 0.6, -2.4),
		Color = GREEN,
	}),
	table.freeze({
		Name = "Snout",
		Size = Vector3.new(1.2, 0.8, 0.6),
		Offset = Vector3.new(0, 0.2, -3.6),
		Color = PINK,
	}),
	table.freeze({
		Name = "LeftEar",
		Size = Vector3.new(0.5, 0.8, 0.4),
		Offset = Vector3.new(-0.7, 1.9, -2.4),
		Color = DARK,
	}),
	table.freeze({
		Name = "RightEar",
		Size = Vector3.new(0.5, 0.8, 0.4),
		Offset = Vector3.new(0.7, 1.9, -2.4),
		Color = DARK,
	}),
	table.freeze({
		Name = "Tail",
		Size = Vector3.new(0.6, 0.6, 1.2),
		Offset = Vector3.new(0, 0.5, 2.5),
		Color = DARK,
	}),
}
table.freeze(Blocks)

local V = Vector3.new
local RGB = Color3.fromRGB

-- Meadow Snoozer: a small round green dozer with a glowing nose.
local SNOOZER_ACCENT = RGB(120, 255, 200)
local SNOOZER = look({
	block("Torso", V(3, 2, 3.4), V(0, 0, 0), RGB(140, 206, 104)),
	block("Head", V(2.2, 2, 2), V(0, 0.6, -2.2), RGB(140, 206, 104)),
	glow("Nose", V(0.8, 0.6, 0.4), V(0, 0.3, -3.4), SNOOZER_ACCENT),
	block("LeftEar", V(0.5, 0.8, 0.4), V(-0.7, 1.9, -2.2), RGB(86, 150, 70)),
	block("RightEar", V(0.5, 0.8, 0.4), V(0.7, 1.9, -2.2), RGB(86, 150, 70)),
	block("Tail", V(0.6, 0.6, 1), V(0, 0.5, 2.2), RGB(86, 150, 70)),
}, SNOOZER_ACCENT)

-- Dandy Dozer: a yellow fluff with a mane and a glowing puff on its tail.
local DOZER_ACCENT = RGB(255, 244, 150)
local DOZER = look({
	block("Torso", V(3.2, 2.2, 4), V(0, 0.1, 0), RGB(240, 196, 72)),
	block("Mane", V(3.6, 2.8, 1.2), V(0, 0.6, -1.9), RGB(255, 226, 120)),
	block("Head", V(2.2, 2, 2), V(0, 0.8, -3), RGB(240, 196, 72)),
	block("Snout", V(1.2, 0.8, 0.6), V(0, 0.4, -4.2), RGB(250, 170, 130)),
	glow("Puff", V(1.2, 1.2, 1.2), V(0, 1, 2.6), DOZER_ACCENT),
}, DOZER_ACCENT)

-- Snorehorn: a heavy blue-grey sleeper with a glowing horn.
local SNOREHORN_ACCENT = RGB(110, 190, 255)
local SNOREHORN = look({
	block("Torso", V(3.6, 2.6, 4.6), V(0, 0.3, 0), RGB(104, 124, 150)),
	block("Head", V(2.6, 2.2, 2.4), V(0, 0.7, -3.2), RGB(104, 124, 150)),
	glow("Horn", V(0.6, 1.6, 0.6), V(0, 2.4, -3.6), SNOREHORN_ACCENT),
	block("LeftEar", V(0.8, 0.5, 0.5), V(-1.4, 1.6, -3), RGB(70, 86, 110)),
	block("RightEar", V(0.8, 0.5, 0.5), V(1.4, 1.6, -3), RGB(70, 86, 110)),
	block("Tail", V(0.8, 0.8, 1.2), V(0, 0.8, 2.8), RGB(70, 86, 110)),
}, SNOREHORN_ACCENT)

-- Thundernap: a big storm-purple brute with glowing bolts down its back.
local THUNDERNAP_ACCENT = RGB(255, 220, 60)
local THUNDERNAP = look({
	block("Torso", V(4.4, 3, 5.6), V(0, 0.5, 0), RGB(84, 62, 130)),
	block("Head", V(3, 2.6, 2.6), V(0, 1, -3.9), RGB(84, 62, 130)),
	block("Jaw", V(2.4, 0.8, 1), V(0, -0.1, -4.6), RGB(56, 40, 92)),
	glow("BoltFront", V(0.6, 0.5, 1.6), V(0, 2.2, -1.2), THUNDERNAP_ACCENT),
	glow("BoltBack", V(0.6, 0.5, 1.6), V(0, 2.2, 1.2), THUNDERNAP_ACCENT),
	block("Tail", V(1, 1, 1.6), V(0, 1.2, 3.4), RGB(56, 40, 92)),
}, THUNDERNAP_ACCENT)

-- Cliffsnorer: a broad rust-red ram with glowing horns; the wild beasts of Canyon are of this species.
local CLIFFSNORER_ACCENT = RGB(255, 120, 40)
local CLIFFSNORER = look({
	block("Torso", V(3.6, 2, 4.8), V(0, 0, 0), RGB(158, 62, 44)),
	block("Hump", V(3, 0.9, 2.4), V(0, 1.3, -0.8), RGB(104, 38, 30)),
	block("Head", V(2.4, 2, 2.2), V(0, 0.7, -3.3), RGB(158, 62, 44)),
	block("Snout", V(1.6, 1, 0.6), V(0, 0.2, -4.6), RGB(224, 178, 128)),
	glow("LeftHorn", V(0.7, 0.7, 1.8), V(-1.5, 1.6, -3.7), CLIFFSNORER_ACCENT),
	glow("RightHorn", V(0.7, 0.7, 1.8), V(1.5, 1.6, -3.7), CLIFFSNORER_ACCENT),
	block("Tail", V(0.7, 0.7, 1), V(0, 0.6, 2.8), RGB(104, 38, 30)),
}, CLIFFSNORER_ACCENT)

local SPECIES: { [string]: SpeciesLook } = {
	meadow_common = SNOOZER,
	meadow_uncommon = DOZER,
	meadow_rare = SNOREHORN,
	meadow_epic = THUNDERNAP,
	canyon_rare = CLIFFSNORER,
}
table.freeze(SPECIES)

local MUTATIONS: { [string]: MutationLook } = {
	Golden = table.freeze({ Accent = RGB(255, 200, 40) }),
	Crystal = table.freeze({ Accent = RGB(120, 230, 255) }),
	Shadow = table.freeze({ Accent = RGB(90, 40, 140) }),
}
table.freeze(MUTATIONS)

-- Provisional: a first look for the grey world, until the art pass.
local BeastLook: BeastLookConfig = table.freeze({
	Blocks = Blocks,
	Species = SPECIES,
	Mutations = MUTATIONS,
	MutationBand = table.freeze({ Thickness = 0.15, Width = 0.6 }),
	Material = Enum.Material.SmoothPlastic,
	ZzzDistance = 60,
	ZzzLift = 3,
	ZzzSize = Vector2.new(3, 1.5),
	-- The font and colors of the HUD, so the Zzz reads as part of the interface.
	ZzzFont = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy),
	ZzzColor = Color3.fromRGB(255, 255, 255),
	ZzzStroke = Color3.fromRGB(12, 20, 26),
	ZzzStrokeThickness = 2,
	ViewCheckSeconds = 0.25,
	CarryOffset = Vector3.new(0, 0.5, -3),
	GlideStuds = 8,
	WritheDegrees = 12,
	WritheSpeed = 8,
	ShakeSeconds = 0.3,
	ShakeStuds = 0.4,
	ShakeSpeed = 45,
	TantrumSeconds = 1.2,
	TantrumRate = 40,
	TantrumLifetime = 0.6,
	TantrumSpeed = 10,
	TantrumSize = 0.8,
	TantrumSpread = 180,
	TantrumColor = Color3.fromRGB(255, 96, 64),
	TantrumHearDistance = 60,
	BeaconHeight = 8,
	BeaconBobStuds = 0.6,
	BeaconBobSpeed = 4,
	BeaconSize = Vector2.new(48, 48),
	BeaconColor = Color3.fromRGB(255, 214, 64),
	BeaconFill = 0.6,
})

return BeastLook
