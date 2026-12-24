--!strict
-- Blows: what comes out of the nose of the giant with each breath, and the dust that jumps from the ground
-- round it with each beat (Config/GiantLooks). Two emitters, made once and moved to each giant.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local Blocks = require(script.Parent.Blocks)

local GROWING = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.35),
	NumberSequenceKeypoint.new(0.3, 0.8),
	NumberSequenceKeypoint.new(1, 1.3),
})
local FADING = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.35),
	NumberSequenceKeypoint.new(0.5, 0.6),
	NumberSequenceKeypoint.new(1, 1),
})
-- How many puffs a sneeze lets out at once, how much faster than a breath, and with how many leaves.
local SNEEZE_PUFFS, SNEEZE_SPEED, SNEEZE_LEAVES = 24, 3.2, 60
-- How wide the ground that shakes is, round the nose.
local GROUND = Vector3.new(70, 1, 70)

local Blows = {}

local nose: Part? = nil
local ground: Part? = nil
local steam: ParticleEmitter? = nil
local dust: ParticleEmitter? = nil
local leaves: ParticleEmitter? = nil
local steamLeft, dustLeft = 0, 0

-- `sequence` times `times`.
local function scaled(sequence: NumberSequence, times: number): NumberSequence
	local points = {}
	for _, point in sequence.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(point.Time, point.Value * times))
	end
	return NumberSequence.new(points)
end

function Blows.mount(parent: Instance)
	local tip = Blocks.unseen("GiantNose", Vector3.new(6, 3, 1), parent)
	local puffs = Blocks.emitter("Steam", GiantLooks.Steam, tip)
	puffs.EmissionDirection = Enum.NormalId.Front
	puffs.SpreadAngle = Vector2.new(14, 14)
	puffs.Drag = 1.5
	local floor = Blocks.unseen("GiantGround", GROUND, parent)
	local cloud = Blocks.emitter("Dust", GiantLooks.Dust, floor)
	cloud.EmissionDirection = Enum.NormalId.Top
	cloud.SpreadAngle = Vector2.new(60, 60)
	for emitter, flying in { [puffs] = GiantLooks.Steam, [cloud] = GiantLooks.Dust } do
		emitter.Size = scaled(GROWING, flying.Size)
		emitter.Transparency = FADING
	end
	local blown = Blocks.emitter("Leaves", GiantLooks.Waves.Sneezed.Flying, tip)
	blown.EmissionDirection = Enum.NormalId.Front
	blown.SpreadAngle = Vector2.new(32, 32)
	blown.Speed = NumberRange.new(25, 62)
	-- They stop short of the camera of who stands in front.
	blown.Drag = 1.6
	blown.Size = NumberSequence.new(1.8, 1)
	nose, ground, steam, dust, leaves = tip, floor, puffs, cloud, blown
end

function Blows.stop()
	steamLeft, dustLeft = 0, 0
	if steam and dust then
		steam.Enabled, dust.Enabled = false, false
	end
end

function Blows.clear()
	for _, part in { nose, ground } do
		part:Destroy()
	end
	nose, ground, steam, dust, leaves = nil, nil, nil, nil, nil
end

-- Goes to the giant `name`.
function Blows.moveTo(name: string)
	local face = GiantLooks.Faces[name]
	if nose and ground then
		nose.CFrame = CFrame.lookAt(face.Nose, face.Nose + face.Blow)
		ground.CFrame = CFrame.new(face.Nose.X, 1, face.Nose.Z)
	end
end

-- A breath out, and a beat of the ground.
function Blows.breathe()
	steamLeft = GiantLooks.Steam.Seconds
end

function Blows.beat()
	dustLeft = GiantLooks.Dust.Seconds
end

-- All of it at once, and far.
function Blows.sneeze()
	if steam and leaves then
		leaves:Emit(SNEEZE_LEAVES)
		local speed = GiantLooks.Steam.Speed
		steam.Speed = NumberRange.new(speed.Min * SNEEZE_SPEED, speed.Max * SNEEZE_SPEED)
		steam:Emit(SNEEZE_PUFFS)
		steam.Speed = speed
	end
	Blows.beat()
end

function Blows.step(seconds: number)
	steamLeft -= seconds
	dustLeft -= seconds
	if steam and dust then
		steam.Enabled, dust.Enabled = steamLeft > 0, dustLeft > 0
	end
end

return Blows
