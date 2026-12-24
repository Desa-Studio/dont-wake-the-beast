--!strict
-- Blocks: the parts and the emitters that GiantView draws with: only seen, never touched.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)

local Blocks = {}

-- A part of `size` in `parent` that nothing bumps into.
function Blocks.part(name: string, size: Vector3, color: Color3, parent: Instance?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.Parent = parent
	return part
end

-- An unseen part of `size`, that carries something.
function Blocks.unseen(name: string, size: Vector3, parent: Instance?): Part
	local part = Blocks.part(name, size, Color3.new(1, 1, 1), parent)
	part.Transparency = 1
	return part
end

-- An emitter in `parent`, off, of what `flying` says.
function Blocks.emitter(name: string, flying: GiantLooks.Flying, parent: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Enabled = false
	emitter.Texture = flying.Texture
	emitter.Color = flying.Colors
	emitter.Rate = flying.Rate
	emitter.Lifetime = NumberRange.new(flying.Life * 0.6, flying.Life)
	emitter.Speed = flying.Speed
	emitter.Acceleration = flying.Pull
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-flying.Spin, flying.Spin)
	emitter.LightEmission = flying.Glow
	emitter.LightInfluence = 0
	emitter.Parent = parent
	return emitter
end

return Blocks
