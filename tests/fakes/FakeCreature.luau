--!strict
-- FakeCreature: a creature of three pieces with clips of a key per second, small enough to
-- check a pose by hand. Its species is the one the client harness gives every beast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Creature = require(ReplicatedStorage.Shared.Types.Creature)

local BONES: { Creature.Bone } = {
	table.freeze({ Name = "Body", Parent = "", Pivot = Vector3.new(0, 1, 0) }),
	table.freeze({ Name = "Head", Parent = "Body", Pivot = Vector3.new(0, 1, -1) }),
	table.freeze({ Name = "Eyes", Parent = "Head", Pivot = Vector3.new(0, 1, -1.5) }),
}
table.freeze(BONES)

local function piece(
	name: string,
	offset: Vector3,
	size: Vector3,
	glow: boolean,
	glowLevel: number?
): Creature.Piece
	return table.freeze({
		Name = name,
		MeshId = `mesh://{name}`,
		Offset = offset,
		Size = size,
		Glow = glow,
		GlowLevel = glowLevel or 1,
	})
end

local PIECES: { Creature.Piece } = {
	piece("Body", Vector3.zero, Vector3.new(2, 1, 2), false),
	piece("Head", Vector3.new(0, 0, -0.5), Vector3.one, false),
	piece("Eyes", Vector3.zero, Vector3.new(0.5, 0.2, 0.2), true, 0.5),
}
table.freeze(PIECES)

local NONE: { string } = {}
local EYES: { string } = { "Eyes" }
local NO_BUBBLE: { number } = {}

local function clip(
	seconds: number,
	loop: boolean,
	tracks: { [string]: { number } },
	hidden: { string },
	bubble: { number }
): Creature.Clip
	return table.freeze({
		Seconds = seconds,
		Loop = loop,
		Fps = 1,
		Tracks = tracks,
		Hidden = hidden,
		Bubble = bubble,
	})
end

-- Asleep the head nods a quarter turn about x and back; the bubble swells and bursts.
local SLEEP: { [string]: { number } } =
	{ Head = { 0, 0, 0, 0, 0, 0, 90, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } }
-- Waking, the head turns a quarter about y and stays there.
local AWAKE: { [string]: { number } } = { Head = { 0, 0, 0, 0, 0, 0, 0, 90, 0, 0, 0, 0 } }
-- Running, the body hops a stud.
local RUN: { [string]: { number } } =
	{ Body = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0 } }
local STILL: { [string]: { number } } = {}

local CLIPS: { [string]: Creature.Clip } = {
	Sleep = clip(2, true, SLEEP, EYES, { 0, 0.3, 0 }),
	Stir = clip(2, true, SLEEP, EYES, NO_BUBBLE),
	Awake = clip(1, false, AWAKE, NONE, NO_BUBBLE),
	Idle = clip(1, true, STILL, NONE, NO_BUBBLE),
	Walk = clip(2, true, RUN, NONE, NO_BUBBLE),
	Run = clip(2, true, RUN, NONE, NO_BUBBLE),
}
table.freeze(CLIPS)

local FakeCreature: Creature.Creature = table.freeze({
	Id = "meadow_common",
	Body = Vector3.new(2, 2, 3),
	TextureId = "texture://studs",
	FarSleepMeshId = "mesh://FarSleep",
	FarSleepOffset = Vector3.new(0, 0.5, 0),
	FarSleepSize = Vector3.new(2, 1, 3),
	FarStandMeshId = "mesh://FarStand",
	FarStandOffset = Vector3.new(0, 1, 0),
	FarStandSize = Vector3.new(2, 2, 3),
	SnoutBone = "Head",
	Snout = Vector3.new(0, 1, -2),
	Bones = BONES,
	Pieces = PIECES,
	Clips = CLIPS,
})

return FakeCreature
