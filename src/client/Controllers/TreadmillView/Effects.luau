--!strict
-- Effects: what one treadmill lets out while somebody trains on it (Config/TreadmillEffects): particles
-- along its belt, round its runner, at its muzzle and over its back, and a light at its head. They are
-- made the first time they show and go with the drawing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EffectLooks = require(ReplicatedStorage.Shared.Config.EffectLooks)
local Config = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local Blocks = require(script.Parent.Blocks)
local Drawing = require(script.Parent.Drawing)
local SeenPart = require(script.Parent.SeenPart)

type Drawing = Drawing.Drawing

export type Effects = {
	read emitters: { ParticleEmitter },
	read light: PointLight?,
	read burst: ParticleEmitter,
	on: boolean,
}

-- The box of each place, in studs, and where it is from the middle of the base; that of the muzzle is
-- measured from the head.
type Box = { read size: Vector3, read at: Vector3 }

local BELT = Looks.Body
local BOXES: { [Config.Place]: { Box } } = {
	Sides = {
		{
			size = Vector3.new(0.6, 0.4, BELT.BeltSize.Z),
			at = Vector3.new(-3.2, 1.2, BELT.BeltShift),
		},
		{
			size = Vector3.new(0.6, 0.4, BELT.BeltSize.Z),
			at = Vector3.new(3.2, 1.2, BELT.BeltShift),
		},
	},
	Runner = { { size = Vector3.new(6, 4, 4), at = Vector3.new(0, 3.5, 1.5) } },
	Muzzle = { { size = Vector3.new(1.5, 0.4, 0.4), at = Vector3.new(0, -1.5, 1.5) } },
	Back = { { size = Vector3.new(5, 0.4, 2), at = Vector3.new(0, 8, -4.5) } },
}
table.freeze(BOXES)
-- Where the head of a treadmill of blocks would be.
local NO_HEAD = Vector3.new(0, 5, -4)

local Effects = {}

local function emitterOf(look: EffectLooks.Particles, rate: number): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Color = look.Color
	emitter.Rate = rate
	emitter.Lifetime = look.Lifetime
	emitter.Size = look.Size
	emitter.Transparency = look.Transparency or NumberSequence.new(0)
	emitter.Speed = look.Speed
	emitter.SpreadAngle = Vector2.new(look.Spread, look.Spread)
	emitter.Acceleration = look.Acceleration or Vector3.zero
	emitter.Drag = look.Drag or 0
	emitter.RotSpeed = look.Spin or NumberRange.new(0)
	emitter.Rotation = if look.Spin then NumberRange.new(0, 360) else NumberRange.new(0)
	emitter.LightEmission = look.LightEmission
	emitter.LightInfluence = look.LightInfluence
	emitter.EmissionDirection = Enum.NormalId.Top
	return emitter
end

-- An invisible box that particles come out of, on `drawing`.
local function boxOn(drawing: Drawing, name: string, size: Vector3, at: Vector3): Part
	local part = SeenPart.new(name, size, drawing.origin * CFrame.new(at), Color3.new(1, 1, 1))
	part.Transparency = 1
	part.CastShadow = false
	return part
end

-- Makes the effects of `drawing`, all of them off.
function Effects.build(drawing: Drawing): Effects
	local look = Config.Levels[math.clamp(drawing.level, 0, #Config.Levels - 1) + 1]
	local model = drawing.model
	local head = if model then model.Head else NO_HEAD
	local accent = if model then model.Accent else Blocks.lookOf(drawing.level).Accent
	local emitters: { ParticleEmitter } = {}
	for _, entry in look.Emitters do
		local boxes = BOXES[entry.Place]
		for _, box in boxes do
			local at = if entry.Place == "Muzzle" then head + box.at else box.at
			local part = boxOn(drawing, `Effects{entry.Place}`, box.size, at)
			local emitter = emitterOf(entry.Look, entry.Look.Rate / #boxes)
			emitter.Parent = part
			part.Parent = drawing.instance
			table.insert(emitters, emitter)
		end
	end
	local core = boxOn(drawing, "EffectsHead", Vector3.new(4, 4, 1), head + Vector3.zAxis)
	local burst = emitterOf(Config.Celebrate, 0)
	burst.Color = ColorSequence.new(accent)
	burst.Parent = core
	local light: PointLight? = nil
	if look.Light > 0 then
		local made = Instance.new("PointLight")
		made.Enabled = false
		made.Color = accent
		made.Brightness = look.Light
		made.Range = Config.LightRange
		made.Parent = core
		light = made
	end
	core.Parent = drawing.instance
	return { emitters = emitters, light = light, burst = burst, on = false }
end

-- Turns `effects` on or off: what is in the air stays until it is over.
function Effects.set(effects: Effects, on: boolean)
	if effects.on == on then
		return
	end
	effects.on = on
	for _, emitter in effects.emitters do
		emitter.Enabled = on
	end
	if effects.light then
		effects.light.Enabled = on
	end
end

-- Celebrates that the treadmill is up.
function Effects.celebrate(effects: Effects)
	effects.burst:Emit(Config.Celebrate.Burst)
end

return Effects
