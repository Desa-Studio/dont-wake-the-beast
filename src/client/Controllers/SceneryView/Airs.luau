--!strict
-- Airs: what floats round the player in each stage and the low mist by the ground, as Config/Scenery has
-- them. SceneryView says where the player is and in which stage.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Scenery)

local TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local MIST_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
-- The box round the player where things float, and how high over them its middle is.
local AIR_BOX, AIR_UP = Vector3.new(150, 40, 150), 14
-- The slab where the mist lies.
local MIST_BOX = Vector3.new(170, 1, 170)
local MIST_THROUGH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.4, 0.86),
	NumberSequenceKeypoint.new(1, 1),
})
local THROUGH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.25, 0.55),
	NumberSequenceKeypoint.new(0.7, 0.5),
	NumberSequenceKeypoint.new(1, 1),
})

local Airs = {}

local box: Part? = nil
local floor: Part? = nil
-- What floats, each with the stage it belongs to.
local emitters: { { read stage: string, read emitter: ParticleEmitter } } = {}

local function buildAir(name: string, air: Config.Air, parent: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Enabled = false
	emitter.Texture = TEXTURE
	emitter.Color = air.Colors
	emitter.LightEmission = air.Glow
	emitter.LightInfluence = 1 - air.Glow
	emitter.Size = NumberSequence.new(air.Size)
	emitter.Transparency = THROUGH
	emitter.Rate = air.Rate
	emitter.Lifetime = NumberRange.new(air.Life * 0.7, air.Life)
	emitter.Speed = NumberRange.new(air.Speed * 0.4, air.Speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = air.Pull
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = parent
	table.insert(emitters, { stage = name, emitter = emitter })
	return emitter
end

local function unseenPart(name: string, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Parent = parent
	return part
end

-- Makes them under `parent`, which owns them, without any on.
function Airs.build(parent: Instance)
	table.clear(emitters)
	local around = unseenPart("Air", AIR_BOX, parent)
	for name, air in Config.Airs do
		buildAir(name, air, around)
	end
	local ground = unseenPart("Mist", MIST_BOX, parent)
	for name, mist in Config.Mists do
		local emitter = buildAir(name, mist, ground)
		emitter.Texture = MIST_TEXTURE
		emitter.Transparency = MIST_THROUGH
	end
	box, floor = around, ground
end

-- Takes them to someone at `place`.
function Airs.follow(place: Vector3)
	if box and floor then
		box.Position = place + Vector3.new(0, AIR_UP, 0)
		floor.Position = Vector3.new(place.X, MIST_BOX.Y, place.Z)
	end
end

-- Lets those of `stage` be seen, and no other.
function Airs.show(stage: string?)
	for _, entry in emitters do
		entry.emitter.Enabled = entry.stage == stage
	end
end

return Airs
