--!strict
-- PaintedRing: a ring of three strokes that runs over the ground and lets go (Config/ParticleSheets.Ring, spec
-- 007, V1): one particle that lies flat. No particle shows in `Low`: Rings draws the plain ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ParticleSheets = require(ReplicatedStorage.Shared.Config.ParticleSheets)
local Sheets = require(script.Parent.Sheets)

-- How a ring goes: `Up` studs over the middle of its spot, as far as `Studs`, in `Seconds`.
export type Way = {
	read Up: number,
	read Color: Color3,
	read Studs: number,
	read Seconds: number,
}
export type PaintedRing = { read middle: Attachment, read emitter: ParticleEmitter }

-- Its picture is 64 pixels to each side of its middle, and the ring is drawn 54 out.
local MARGIN = 64 / 54

local PaintedRing = {}

-- Whether its picture is here.
function PaintedRing.isReady(): boolean
	return Sheets.isHere(ParticleSheets.Ring)
end

-- A new one, out, without a parent.
function PaintedRing.build(): PaintedRing
	local middle = Instance.new("Attachment")
	middle.Name = "PaintedRing"
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.LightEmission = 0
	emitter.LightInfluence = 0
	-- Slow enough to stay, and not still: the way it goes is what lays it flat.
	emitter.Speed = NumberRange.new(0.01)
	emitter.SpreadAngle = Vector2.zero
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	Sheets.wear(emitter, ParticleSheets.Ring)
	emitter.Parent = middle
	return { middle = middle, emitter = emitter }
end

-- Lets `ring` go around `spot`: most of its way at once, as Rings.
function PaintedRing.play(ring: PaintedRing, spot: BasePart, way: Way)
	-- The size of a particle that lies flat goes from its middle to its side (seen in Studio).
	local full = way.Studs * MARGIN
	ring.middle.Position = Vector3.new(0, way.Up, 0)
	ring.middle.Parent = spot
	ring.emitter.Color = ColorSequence.new(way.Color)
	ring.emitter.Lifetime = NumberRange.new(way.Seconds)
	ring.emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, full * 0.3),
		NumberSequenceKeypoint.new(0.2, full * 0.85),
		NumberSequenceKeypoint.new(1, full),
	})
	ring.emitter:Emit(1)
end

-- Puts `ring` out.
function PaintedRing.clear(ring: PaintedRing)
	ring.emitter:Clear()
end

return PaintedRing
