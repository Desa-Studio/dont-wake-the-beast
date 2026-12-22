--!strict
-- FakeSleeper: FakeCreature with a body of its own to sleep in. It has no clip for Sleep nor for
-- Stir: asleep it only breathes, with the numbers of decision D122 of spec 002.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local FakeCreature = require(script.Parent.FakeCreature)

local BREATHS: { [string]: Creature.Breath } = {
	Sleep = table.freeze({
		Seconds = 4,
		Inhale = 1.6,
		Taller = 0.025,
		Wider = 0.015,
		Bubble = 0.3,
	}),
	Stir = table.freeze({
		Seconds = 1.6,
		Inhale = 0.64,
		Taller = 0.0125,
		Wider = 0.0075,
		Bubble = 0,
	}),
}
table.freeze(BREATHS)

-- The glow is off the middle of the body, so that it moves as the body grows.
local ASLEEP: Creature.Asleep = table.freeze({
	MeshId = "mesh://SleepBody",
	Offset = Vector3.new(0, 0.5, 0),
	Size = Vector3.new(2, 1, 3),
	GlowMeshId = "mesh://SleepGlow",
	GlowOffset = Vector3.new(0.5, 1, 1),
	GlowSize = Vector3.new(0.4, 0.2, 0.4),
	GlowLevel = 0.5,
	Snout = Vector3.new(0, 0.5, -1.5),
	Breaths = BREATHS,
})

local CLIPS: { [string]: Creature.Clip } = table.clone(FakeCreature.Clips)
CLIPS.Sleep = nil
CLIPS.Stir = nil
table.freeze(CLIPS)

-- Reason: the fake is read-only by type; a copy with other clips is built loosely.
local copy: any = table.clone(FakeCreature)
copy.Clips = CLIPS
copy.Asleep = ASLEEP

local FakeSleeper: Creature.Creature = table.freeze(copy)

return FakeSleeper
