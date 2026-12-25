--!strict
-- Specks: the particles that come out of a mutated beast and of a star, from a row of Config/WonderLooks
-- (spec 007, J4). They are made off: whoever makes them says when they come out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Sheets = require(script.Parent.Sheets)

-- They fly out every way.
local ALL_AROUND = Vector2.new(180, 180)
local SPIN = NumberRange.new(-60, 60)

local Specks = {}

-- A new emitter of `look`, off and without a parent.
function Specks.build(look: WonderLooks.SpeckLook): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Specks"
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Rate = look.Rate
	emitter.Color = look.Color
	emitter.Size = look.Size
	emitter.Lifetime = look.Lifetime
	emitter.Speed = look.Speed
	emitter.SpreadAngle = ALL_AROUND
	emitter.Acceleration = Vector3.yAxis * look.Rise
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = SPIN
	emitter.LightEmission = look.Glow
	emitter.ZOffset = look.Over
	-- From the skin out: what is born inside a beast is never seen.
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	emitter.LightInfluence = 0
	Sheets.wear(emitter, look.Sheet)
	return emitter
end

-- The emitters of `looks` under `spot`, off.
function Specks.fill(spot: BasePart, looks: { WonderLooks.SpeckLook }): { ParticleEmitter }
	local emitters = {}
	for _, look in looks do
		local emitter = Specks.build(look)
		emitter.Parent = spot
		table.insert(emitters, emitter)
	end
	return emitters
end

-- Has all of `emitters` give specks or not.
function Specks.set(emitters: { ParticleEmitter }, isOn: boolean)
	for _, emitter in emitters do
		emitter.Enabled = isOn
	end
end

return Specks
