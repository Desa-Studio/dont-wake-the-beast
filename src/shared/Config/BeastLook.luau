--!strict
-- BeastLook: how the client draws a beast, in studs: the look of each species (SpeciesLooks) and of
-- each mutation around the server's body, the Zzz over a sleeping one, where it sits in its
-- carrier's arms and how it moves and shows on the trip.
local BlockTypes = require(script.Parent.Parent.Types.Block)
local SpeciesLooks = require(script.Parent.SpeciesLooks)

-- One block of the drawing, from the center of the server's body.
export type Block = BlockTypes.Block

export type SpeciesLook = SpeciesLooks.SpeciesLook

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
	-- How far above the body the Zzz floats, how far at least above the highest block, and its size.
	read ZzzLift: number,
	read ZzzClear: number,
	read ZzzSize: Vector2,
	read ZzzFont: Font,
	read ZzzColor: Color3,
	read ZzzStroke: Color3,
	read ZzzStrokeThickness: number,
	-- How often the client looks again at which beasts snore and which one is in reach.
	read ViewCheckSeconds: number,
	-- Where a carried beast sits, from its carrier's root part: up at the chest, in front.
	read CarryOffset: Vector3,
	-- The room a beast is drawn in in the arms, in studs: a bigger one is drawn smaller, so its
	-- carrier sees where they go. And how far from the carrier's middle the near end
	-- of one of those stays.
	read CarryRoom: Vector3,
	read CarryGap: number,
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

local MUTATIONS: { [string]: MutationLook } = {
	Golden = table.freeze({ Accent = Color3.fromRGB(255, 200, 40) }),
	Crystal = table.freeze({ Accent = Color3.fromRGB(120, 230, 255) }),
	Shadow = table.freeze({ Accent = Color3.fromRGB(90, 40, 140) }),
}
table.freeze(MUTATIONS)

local BeastLook: BeastLookConfig = table.freeze({
	Blocks = Blocks,
	Species = SpeciesLooks,
	Mutations = MUTATIONS,
	MutationBand = table.freeze({ Thickness = 0.15, Width = 0.6 }),
	Material = Enum.Material.SmoothPlastic,
	ZzzDistance = 60,
	ZzzLift = 3,
	ZzzClear = 1,
	ZzzSize = Vector2.new(3, 1.5),
	-- The font and colors of the HUD, so the Zzz reads as part of the interface.
	ZzzFont = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy),
	ZzzColor = Color3.fromRGB(255, 255, 255),
	ZzzStroke = Color3.fromRGB(12, 20, 26),
	ZzzStrokeThickness = 2,
	ViewCheckSeconds = 0.25,
	CarryOffset = Vector3.new(0, 0.5, -3),
	CarryRoom = Vector3.new(6, 5, 8),
	CarryGap = 0.8,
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
