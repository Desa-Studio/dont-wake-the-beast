--!strict
-- Shower: the gold that rains down a column of light over the pen of who got a Legendary home, high enough to be seen from the
-- plaza by the whole server (spec 007, J1). It is one part that moves to the pen, made once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.NightLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local LOOK = Looks.Shower

local Shower = {}

local spot: Part? = nil
local emitters: { ParticleEmitter } = {}
local ray: Beam? = nil
-- How long it still rains; 0 while it does not.
local left = 0

local function build(look: Looks.Rain): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Color = look.Color
	emitter.Rate = look.Rate
	emitter.Lifetime = NumberRange.new(look.Life * 0.8, look.Life)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, look.Size),
		NumberSequenceKeypoint.new(0.8, look.Size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Speed = NumberRange.new(look.Speed * 0.6, look.Speed)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-look.Spin, look.Spin)
	emitter.LightEmission = look.LightEmission
	emitter.LightInfluence = 0
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	return emitter
end

-- The column of light through the gold, from the ground.
local function buildRay(part: Part): Beam
	local look = LOOK.Ray
	local foot, top = Instance.new("Attachment"), Instance.new("Attachment")
	foot.Position = Vector3.new(0, -LOOK.Height, 0)
	top.Position = Vector3.new(0, look.Tall - LOOK.Height, 0)
	foot.Parent, top.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Name = "Ray"
	beam.Attachment0, beam.Attachment1 = foot, top
	beam.Width0, beam.Width1 = look.Wide, look.Wide
	beam.Segments = 1
	beam.FaceCamera = true
	beam.Color = look.Color
	beam.Transparency = look.Transparency
	beam.LightEmission = look.LightEmission
	beam.LightInfluence = 0
	beam.Enabled = false
	beam.Parent = part
	return beam
end

local function setRaining(isRaining: boolean)
	if ray then
		ray.Enabled = isRaining
	end
	for _, emitter in emitters do
		emitter.Enabled = isRaining
	end
end

-- Hangs the gold from `part`, which it moves from pen to pen.
function Shower.build(part: Part)
	part.Size = LOOK.Box
	spot, ray = part, buildRay(part)
	for _, look in LOOK.Rains do
		local emitter = build(look)
		emitter.Parent = part
		table.insert(emitters, emitter)
	end
end

-- Rains over the pen of `plot`, unless the row has no such plot.
function Shower.play(plot: number)
	local part = spot
	if part == nil or plot % 1 ~= 0 or plot < 1 or plot > WorldConfig.PlotCount then
		return
	end
	local pen = WorldLayout.plot(plot).pen
	part.Position = Vector3.new(pen.x, LOOK.Height, pen.z)
	left = LOOK.Seconds
	setRaining(true)
end

-- `seconds` went by.
function Shower.step(seconds: number)
	if left > 0 then
		left = math.max(0, left - seconds)
		if left == 0 then
			setRaining(false)
		end
	end
end

-- Forgets what it made; whoever owns the part takes it away.
function Shower.clear()
	table.clear(emitters)
	spot, ray, left = nil, nil, 0
end

return Shower
