--!strict
-- FakeMutant: FakeSleeper with a variant of its own for Golden, whose meshes, boxes and glow are not
-- those of the base, and none for any other mutation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local FakeSleeper = require(script.Parent.FakeSleeper)

local BASE = assert(FakeSleeper.Asleep, "expected a sleeping body")

local PIECES: { Creature.Piece } = {}
for _, piece in FakeSleeper.Pieces do
	table.insert(
		PIECES,
		table.freeze({
			Name = piece.Name,
			MeshId = `mesh://Golden{piece.Name}`,
			Offset = piece.Offset + Vector3.new(0, 0.25, 0),
			Size = piece.Size,
			Glow = piece.Glow,
			GlowLevel = 0.25,
		})
	)
end
table.freeze(PIECES)

local ASLEEP: Creature.Asleep = table.freeze({
	MeshId = "mesh://GoldenSleepBody",
	Offset = Vector3.new(0, 0.75, 0),
	Size = Vector3.new(2, 1.5, 3),
	GlowMeshId = "mesh://GoldenSleepGlow",
	GlowOffset = BASE.GlowOffset,
	GlowSize = BASE.GlowSize,
	GlowLevel = 0.25,
	Snout = BASE.Snout,
	Breaths = BASE.Breaths,
})

local VARIANTS: { [string]: Creature.Variant } = {
	Golden = table.freeze({
		Pieces = PIECES,
		FarSleepMeshId = "mesh://GoldenFarSleep",
		FarSleepOffset = Vector3.new(0, 0.75, 0),
		FarSleepSize = Vector3.new(2, 1.5, 3),
		FarStandMeshId = "mesh://GoldenFarStand",
		FarStandOffset = Vector3.new(0, 1.25, 0),
		FarStandSize = Vector3.new(2, 2.5, 3),
		Asleep = ASLEEP,
	}),
}
table.freeze(VARIANTS)

-- Reason: the fake is read-only by type; a copy with variants is built loosely.
local copy: any = table.clone(FakeSleeper)
copy.Variants = VARIANTS

local FakeMutant: Creature.Creature = table.freeze(copy)

return FakeMutant
