--!strict
-- BeastLook: how the client draws a beast, in studs: the look of each species (SpeciesLooks) and of
-- each mutation around the server's body, how its carrier holds it and how it moves and shows on
-- the trip.
local BlockTypes = require(script.Parent.Parent.Types.Block)
local SpeciesLooks = require(script.Parent.SpeciesLooks)

-- One block of the drawing, from the center of the server's body.
export type Block = BlockTypes.Block

export type SpeciesLook = SpeciesLooks.SpeciesLook

-- The look of a mutation: the color its neon takes (decision D67), and all of a creature whose variant
-- is missing.
export type MutationLook = { read Accent: Color3 }

-- The neon band round the body of a beast with a mutation: how far it stands out of the body on
-- each side and how wide it is along the body.
export type MutationBand = { read Thickness: number, read Width: number }

-- How a carried beast is held (decision D100), from the middle of its carrier: it lies across the
-- chest, on the forearms, with both hands under its belly.
export type HoldLook = {
	-- From the middle of the carrier to the front of their chest, and how far into it the side of the
	-- beast goes.
	read BodyDepth: number,
	read Overlap: number,
	-- How high its belly is, and the hands under it.
	read Forearm: number,
	-- How far each hand is to its side, and in front.
	read HandSpread: number,
	read HandDepth: number,
	-- How long a hand takes to follow the chest. With any time at all it slides on the beast at
	-- every step: 0.7 studs with 0.1 seconds, 0.1 with none.
	read SmoothTime: number,
}

export type BeastLookConfig = {
	-- The look of a species that has no entry in `Species`.
	read Blocks: { Block },
	read Species: { [string]: SpeciesLook },
	-- A beast with a mutation paints every neon block of its look in the mutation's accent and
	-- wears a band of it round its body, so that it stands out even when its species' accent is
	-- close to the mutation's. That is for a beast of blocks: one with a creature of its own is drawn
	-- with its variant, or with its base painted in the accent.
	read Mutations: { [string]: MutationLook },
	read MutationBand: MutationBand,
	read Material: Enum.Material,
	-- How close to the camera a sleeping beast shows the mark of its weight, and how far over the
	-- top of its drawing the middle of that mark stays at least.
	read MarkDistance: number,
	read MarkClear: number,
	-- The letters that float in the world: over the coins of a pen and over a loose beast.
	read LabelFont: Font,
	read LabelStroke: Color3,
	read LabelStrokeThickness: number,
	-- How often the client looks again at where the beasts are and which one is in reach.
	read ViewCheckSeconds: number,
	read Hold: HoldLook,
	-- The room a beast is drawn in in the arms, in studs, X and Z along the beast's own: a bigger one
	-- is drawn smaller, so that two arms can hold it and its carrier sees where they go.
	read CarryRoom: Vector3,
	-- Farther than this from the camera, a calm beast that somebody else carries moves in one of every two
	-- frames.
	read CarryEveryFrameStuds: number,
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
	-- How close to the player the nearest sleeping beast must lie for its snore to be heard.
	read SnoreHearDistance: number,
	-- How far above a loose beast its beacon floats, how it bobs there, its size on screen in px
	-- and its color, also that of the outline of the beast it marks. Not gold: that is what a
	-- Legendary and a Golden beast look like.
	read BeaconHeight: number,
	read BeaconBobStuds: number,
	read BeaconBobSpeed: number,
	read BeaconSize: Vector2,
	read BeaconColor: Color3,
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
	MarkDistance = 60,
	MarkClear = 2,
	-- The font and colors of the HUD, so that the letters read as part of the interface.
	LabelFont = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy),
	LabelStroke = Color3.fromRGB(12, 20, 26),
	LabelStrokeThickness = 2,
	ViewCheckSeconds = 0.25,
	Hold = table.freeze({
		BodyDepth = 0.5,
		Overlap = 0.3,
		Forearm = -0.2,
		HandSpread = 1.1,
		HandDepth = 1.4,
		SmoothTime = 0,
	}),
	CarryRoom = Vector3.new(4.2, 2.8, 6.5),
	CarryEveryFrameStuds = 120,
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
	SnoreHearDistance = 40,
	BeaconHeight = 8,
	BeaconBobStuds = 0.6,
	BeaconBobSpeed = 4,
	BeaconSize = Vector2.new(48, 48),
	BeaconColor = Color3.fromRGB(255, 255, 255),
})

return BeastLook
