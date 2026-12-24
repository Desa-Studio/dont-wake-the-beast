--!strict
-- Wave: what crosses the whole map from the giant at its ending, one way and the other (Config/GiantLooks):
-- a strip on the ground, a veil that stands on it and a low crest that is what is made out by day. As it goes by each player, something flies round
-- them and the light of the place changes for a moment. Everybody sees it, wherever they are.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local GiantTypes = require(ReplicatedStorage.Shared.Types.Giant)
local Blocks = require(script.Parent.Blocks)

-- What goes one way: the part that carries the strip, the veil and the crest.
type Front = { read part: Part, read way: number }

-- The box where things fly, how high over the player its middle is and how far ahead of the camera: one
-- that is born beside the lens covers the screen.
local BOX, UP = Vector3.new(56, 18, 32), 6
local AHEAD = 34
local LIFT = 0.7
-- The share of its time in which the light comes; it goes in the rest.
local COMING = 0.25
local SHOWING = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.15, 0.1),
	NumberSequenceKeypoint.new(0.75, 0.2),
	NumberSequenceKeypoint.new(1, 1),
})

local Wave = {}

local home: Instance? = nil
local fronts: { [string]: { Front } } = {}
local box: Part? = nil
local flying: { [string]: ParticleEmitter } = {}
local kind: string? = nil
local start, elapsed = 0, 0
-- When it went by the player; nil before.
local passedAt: number? = nil

local function beamOf(part: Part, from: CFrame, to: CFrame, look: GiantLooks.Wave): Beam
	local first, last = Instance.new("Attachment"), Instance.new("Attachment")
	first.CFrame, last.CFrame = from, to
	first.Parent, last.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = first, last
	local wide = WorldLayout.rowWidth()
	beam.Width0, beam.Width1 = wide, wide
	beam.Segments = 8
	beam.LightInfluence = 0
	beam.LightEmission = look.Glow
	beam.Color = look.Colors
	beam.Parent = part
	return beam
end

local function buildFront(look: GiantLooks.Wave, way: number): Front
	local part = Blocks.unseen("GiantWave", Vector3.one, nil)
	-- A beam goes along the X of its attachments and is as wide as it says along their Y (seen in Studio).
	local along = CFrame.fromMatrix(Vector3.zero, -Vector3.zAxis, Vector3.xAxis, -Vector3.yAxis)
	local up = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.xAxis, -Vector3.zAxis)
	local half = Vector3.new(0, 0, look.Deep / 2)
	local strip = beamOf(part, along + half, along - half, look)
	strip.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, look.Strip),
		NumberSequenceKeypoint.new(1, 1),
	})
	local veil = beamOf(part, up, up + Vector3.new(0, look.Tall, 0), look)
	veil.Transparency = NumberSequence.new(look.Veil, 1)
	local crest = beamOf(part, up, up + Vector3.new(0, look.Crest, 0), look)
	crest.Color = ColorSequence.new(look.CrestColor)
	crest.Transparency = NumberSequence.new(look.CrestFade, 1)
	return { part = part, way = way }
end

-- Makes both waves, out of sight, for `parent`.
function Wave.mount(parent: Instance)
	local around = Blocks.unseen("GiantAir", BOX, parent)
	for name, look in GiantLooks.Waves do
		fronts[name] = { buildFront(look, -1), buildFront(look, 1) }
		local emitter = Blocks.emitter(name, look.Flying, around)
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(look.Flying.Size)
		emitter.Transparency = SHOWING
		flying[name] = emitter
	end
	box, home = around, parent
end

function Wave.stop()
	local now = kind
	if now then
		for _, front in fronts[now] do
			front.part.Parent = nil
		end
		flying[now].Enabled = false
	end
	kind, passedAt = nil, nil
end

function Wave.clear()
	Wave.stop()
	for _, pair in fronts do
		for _, front in pair do
			front.part:Destroy()
		end
	end
	if box then
		box:Destroy()
	end
	table.clear(fronts)
	table.clear(flying)
	box, home = nil, nil
end

-- Whether one crosses the map.
function Wave.isOn(): boolean
	return kind ~= nil
end

-- One begins at the depth `z` of the map.
function Wave.send(ending: GiantTypes.Ending, z: number)
	Wave.stop()
	kind, start, elapsed = ending, z, 0
end

-- How much of the light of the wave there is `since` seconds after it went by, from 0 to 1.
local function lightAt(since: number, seconds: number): number
	local done = since / seconds
	return math.clamp(if done < COMING then done / COMING else (1 - done) / (1 - COMING), 0, 1)
end

-- Where things fly for a player at `place` seen from `camera`.
local function airAt(place: Vector3, camera: Vector3?): CFrame
	local way = if camera then (place - camera) * Vector3.new(1, 0, 1) else Vector3.zero
	if camera == nil or way.Magnitude < 0.1 then
		return CFrame.new(place + Vector3.new(0, UP, 0))
	end
	local middle = Vector3.new(camera.X, place.Y + UP, camera.Z) + way.Unit * AHEAD
	return CFrame.lookAt(middle, middle + way)
end

-- Moves it on by `seconds` for a player at `place` seen from `camera`. Returns its look and how much of its light there is
-- where they are, or nil when none crosses the map.
function Wave.step(seconds: number, place: Vector3, camera: Vector3?): (GiantLooks.Wave?, number)
	local now = kind
	if now == nil then
		return nil, 0
	end
	local look = GiantLooks.Waves[now]
	elapsed += seconds
	local reach = elapsed * look.Speed + elapsed ^ 2 * look.Push / 2
	local bounds = WorldLayout.bounds()
	local near = bounds.center.z + bounds.size.z / 2 + look.Deep
	local far = bounds.center.z - bounds.size.z / 2 - look.Deep
	local isCrossing = false
	for _, front in fronts[now] do
		local z = start + front.way * reach
		local isIn = z <= near and z >= far
		isCrossing = isCrossing or isIn
		front.part.CFrame = CFrame.new(0, LIFT, z)
		local parent = if isIn then home else nil
		if front.part.Parent ~= parent then
			front.part.Parent = parent
		end
	end
	if passedAt == nil and reach >= math.abs(place.Z - start) then
		passedAt = elapsed
	end
	local since = if passedAt then elapsed - passedAt else nil
	if box then
		box.CFrame = airAt(place, camera)
	end
	flying[now].Enabled = since ~= nil and since < look.Flying.Seconds
	if not isCrossing and since and since > look.LightSeconds then
		Wave.stop()
		return nil, 0
	end
	return look, if since then lightAt(since, look.LightSeconds) else 0
end

return Wave
