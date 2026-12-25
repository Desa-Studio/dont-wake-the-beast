--!strict
-- Creature: the data of a creature's own model, as creatures/gen writes it into
-- Config/Creatures. Lengths are studs and turns are degrees. A creature is a set of rigid pieces,
-- one per bone, that the client moves with the keys of a clip (spec 002, decision D65).

-- A joint. Its pivot is where it turns, from the creature's origin on the ground under the
-- middle of its body, at rest. Only the body has no parent: its `Parent` is empty.
export type Bone = { read Name: string, read Parent: string, read Pivot: Vector3 }

-- The rigid piece of the bone of the same name. A mesh part has its origin at the middle of its
-- box: `Offset` is where that middle is from the bone's pivot. A glow piece is drawn in neon.
export type Piece = {
	read Name: string,
	read MeshId: string,
	read Offset: Vector3,
	read Size: Vector3,
	read Glow: boolean,
	-- How bright a glow piece is drawn, from 0 to 1: its colours times this. At 0 it is drawn
	-- like any other piece, without glow.
	read GlowLevel: number,
}

-- An animation. Every track holds `Seconds * Fps + 1` keys of six numbers: the turn about x, y
-- and z, then the shift along them, both from rest. A bone without a track stays at rest. A
-- clip that loops ends on its first key.
export type Clip = {
	read Seconds: number,
	read Loop: boolean,
	read Fps: number,
	read Tracks: { [string]: { number } },
	-- The pieces that are not shown while it plays.
	read Hidden: { string },
	-- The radius of the snore bubble at every key; 0 is no bubble, and so is an empty list.
	read Bubble: { number },
}

-- How a sleeping body breathes: it grows and comes back, over and over, and nothing else moves.
export type Breath = {
	-- The whole breath, and how much of it is breathing in.
	read Seconds: number,
	read Inhale: number,
	-- How much its height, and its width and length, grow at the top of the breath: shares of 1.
	read Taller: number,
	read Wider: number,
	-- The radius the snore bubble grows to as it breathes out; 0 is no bubble.
	read Bubble: number,
}

-- The body a creature sleeps in: one mesh in the pose of the real animal, drawn instead of the
-- pieces, and one more with all that glows on it (spec 002, decision D121). The offsets are where
-- the middle of each box is from the creature's origin.
export type Asleep = {
	read MeshId: string,
	read Offset: Vector3,
	read Size: Vector3,
	-- Empty when nothing glows.
	read GlowMeshId: string,
	read GlowOffset: Vector3,
	read GlowSize: Vector3,
	read GlowLevel: number,
	-- Where the snore bubble grows, from the creature's origin.
	read Snout: Vector3,
	-- One for Sleep and one for Stir.
	read Breaths: { [string]: Breath },
}

-- What a creature with a mutation is drawn with instead of its own: other pieces on the same bones,
-- other far meshes and another sleeping body. Its bones and its clips are the creature's (decision
-- D96 of spec 002).
export type Variant = {
	read Pieces: { Piece },
	read FarSleepMeshId: string,
	read FarSleepOffset: Vector3,
	read FarSleepSize: Vector3,
	read FarStandMeshId: string,
	read FarStandOffset: Vector3,
	read FarStandSize: Vector3,
	read Asleep: Asleep?,
}

export type Creature = {
	-- The species id of Config/Beasts.
	read Id: string,
	-- The mutation it is drawn in: only a drawing has one, and not the data of a species.
	read Mutation: string?,
	-- The size of the server's stand-in body.
	read Body: Vector3,
	read TextureId: string,
	-- The far level: the whole creature as one mesh, asleep and standing. `Offset` is where the
	-- middle of its box is from the creature's origin.
	read FarSleepMeshId: string,
	read FarSleepOffset: Vector3,
	read FarSleepSize: Vector3,
	read FarStandMeshId: string,
	read FarStandOffset: Vector3,
	read FarStandSize: Vector3,
	-- Where the snore bubble grows: a point that moves with `SnoutBone`. A creature without a
	-- snout has an empty `SnoutBone`.
	read SnoutBone: string,
	read Snout: Vector3,
	read Bones: { Bone },
	read Pieces: { Piece },
	read Clips: { [string]: Clip },
	-- Without it the creature sleeps with its pieces, moved by its clips Sleep and Stir.
	read Asleep: Asleep?,
	-- By the name of the mutation, those that have one.
	read Variants: { [string]: Variant }?,
}

-- Where an eye is: its middle over the skin, the way it looks, and which way the snout is over the skin.
export type Seat = {
	read At: Vector3,
	read Out: Vector3,
	read Side: Vector3,
	-- How much further out of the skin the brow of the eye goes there, in studs.
	read Brow: number,
}

-- An eye of a creature: the piece it is on and its seat from the pivot of that piece's bone; its seat asleep,
-- from the origin of the creature, or nil for one that lies against something; and half its width and height.
export type Eye = {
	read Piece: string,
	read Half: Vector2,
	read Seat: Seat,
	read Lying: Seat?,
}

-- The colours of the lids, the brows and the eyes of a face.
export type Tint = { read Lid: Color3, read Brow: Color3, read Glow: Color3 }

-- What a face is drawn with over a creature: its eyes and their colours, and those of each of its mutations.
export type Face = {
	read Tint: Tint,
	read Tints: { [string]: Tint },
	read Eyes: { Eye },
}

-- How much of the drawings a client shows: `Low` moves fewer creatures, only nearer ones, and
-- takes the glow off their bright parts (decision D29 of spec 002).
export type Detail = "High" | "Low"

return nil
