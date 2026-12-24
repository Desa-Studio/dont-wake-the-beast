--!strict
-- BearerRules: how a body is held with a beast in its arms, by how heavy it is for its carrier, and what
-- it does for a moment around one: crouch to catch it, lift it, rock it to calm it, put it down and jump
-- when it wakes up (spec 005, decision D10). Each writes in the pose it is given.
local Poses = require(script.Parent.Parent.Config.Poses)
local Pose = require(script.Parent.Parent.Types.Pose)
local GaitRules = require(script.Parent.GaitRules)

type Pose = Pose.Pose
type Legs = Pose.Legs

-- Somebody with a beast in the arms: `moving` goes from 0, standing, to 1, walking; `load`, from a
-- beast they do not feel to the heaviest one; `seconds`, since they have it.
export type Carry = {
	read phase: number,
	read seconds: number,
	read moving: number,
	read load: number,
	-- How far to a side they rock it to calm it, from -1 to 1, and how much they are at it, from 0 to 1.
	read rocking: number,
	read calm: number,
	-- Where the hands hold it, from the root.
	read hands: Pose.Hands,
	read legs: Legs,
}

-- Somebody doing something that takes a moment.
export type Moment = { read seconds: number, read moving: number, read legs: Legs }

-- How a beast is held at one moment: where the hands are and where it is from where it is held.
export type Grip = { read hands: Pose.Hands, read sway: CFrame }

local CARRY, MOMENTS = Poses.Carry, Poses.Moments
local rad, mix = math.rad, GaitRules.mix
local HALF = 0.5
-- How sharp the hitch of a heavy beast is: most of the time there is none.
local HITCH_SHARP = 24

local BearerRules = {}

local function smooth(value: number): number
	local at = math.clamp(value, 0, 1)
	return at * at * (3 - 2 * at)
end

-- How much of a carrier's walk is that of a heavy load, from 0 to 1: the avatar walks as always with a
-- light one.
function BearerRules.heaviness(load: number): number
	return smooth((load - CARRY.Heavy[1]) / (CARRY.Heavy[2] - CARRY.Heavy[1]))
end

-- The steps per second of somebody who carries `load` at `speed` studs per second.
function BearerRules.cadence(speed: number, load: number): number
	local stride = mix(CARRY.Stride, load) + CARRY.StridePerSpeed * speed
	return math.min(speed / stride, Poses.Pull.MaxCadence)
end

-- How far down somebody still is `seconds` after they caught it, from 1, on the ground, to 0.
function BearerRules.lift(seconds: number): number
	return 1 - smooth(seconds / CARRY.LiftSeconds)
end

-- Where the beast is from where it is held: lower with its weight and while it is lifted, with the steps
-- and hitched up now and then, and from side to side while it is rocked.
local function swayOf(carry: Carry, heavy: number, lift: number): CFrame
	local waddle = rad(mix(CARRY.Waddle, carry.load)) * heavy * math.sin(carry.phase) * carry.moving
	local pulse = math.max(0, math.sin(2 * math.pi * carry.seconds / CARRY.HitchEvery))
	local hitch = CARRY.Hitch * heavy * (1 - carry.moving) * (1 - carry.calm) * pulse ^ HITCH_SHARP
	local up = hitch - CARRY.Sink * carry.load * heavy - CARRY.LiftDrop * lift
	local rocking = carry.rocking
	return CFrame.new(CARRY.RockStuds * rocking, up, 0)
		* CFrame.Angles(0, 0, waddle * HALF - rad(CARRY.RockTurn) * rocking)
end

-- Writes in `pose` somebody who holds a beast, and returns where it is from where it is held.
function BearerRules.carry(pose: Pose, carry: Carry): CFrame
	local load, phase, moving = carry.load, carry.phase, carry.moving
	local heavy, lift = BearerRules.heaviness(load), BearerRules.lift(carry.seconds)
	local sway = swayOf(carry, heavy, lift)
	local step = math.sin(phase) * moving
	local waddle = rad(mix(CARRY.Waddle, load)) * step
	-- Whoever walks off while they lift it bends only the back.
	local crouch = lift * math.max(heavy, 1 - moving)
	local down = rad(CARRY.LiftLean) * lift
	local hips = down * HALF * crouch
	local arch = rad(mix(CARRY.Arch, load)) * (1 - lift)
	local gait = {
		swing = rad(mix(CARRY.Swing, load)) * moving,
		flex = rad(CARRY.Flex) * moving,
		bend = rad(mix(CARRY.Bend, load)) * (1 - lift) + rad(CARRY.LiftBend) * crouch,
		apart = rad(mix(CARRY.Apart, load)),
	}
	-- The hips go forward under the weight and the back leans the other way.
	local tilt = CFrame.Angles(arch * HALF - hips, 0, waddle)
	GaitRules.walk(pose, { phase = phase, gait = gait, legs = carry.legs, hips = tilt, up = 0 })
	local lean = rad(CARRY.RockTurn) * HALF * carry.rocking
	local bow = rad(CARRY.RockHead) * carry.calm
	local turns = pose.turns
	turns.Waist = CFrame.Angles(arch + hips - down, 0, waddle * HALF - lean)
	turns.Neck = CFrame.Angles(-arch - bow, 0, -waddle)
	turns.LeftWrist, turns.RightWrist = CFrame.identity, CFrame.identity
	local hands = carry.hands
	local near = Vector3.new(0, 0, CARRY.Near * load * heavy)
	pose.hands = { left = sway * (hands.left + near), right = sway * (hands.right + near) }
	pose.body = math.max(heavy, lift, carry.calm)
	pose.legs = math.max(heavy, (1 - moving) * math.max(lift, carry.calm))
	return sway
end

-- Bends the whole body down by `bend` of the knees and `lean` of the back, in radians. Whoever moves keeps the legs of their animation, so only their back bends.
local function stoop(pose: Pose, moment: Moment, bend: number, lean: number)
	local still = 1 - moment.moving
	local hips = lean * HALF * still
	local gait = { swing = 0, flex = 0, bend = bend * still, apart = rad(CARRY.Apart[2]) }
	local tilt = CFrame.Angles(-hips, 0, 0)
	GaitRules.walk(pose, { phase = 0, gait = gait, legs = moment.legs, hips = tilt, up = 0 })
	pose.turns.Waist = CFrame.Angles(hips - lean, 0, 0)
	pose.turns.Neck = CFrame.identity
	pose.turns.LeftWrist, pose.turns.RightWrist = CFrame.identity, CFrame.identity
	pose.body, pose.legs = 1, still
end

local function mirrored(right: Vector3): Vector3
	return right * Vector3.new(-1, 1, 1)
end

-- Writes in `pose` somebody crouched over a sleeping beast, patting it with one hand and the other so
-- that it does not wake up.
function BearerRules.catch(pose: Pose, moment: Moment)
	stoop(pose, moment, rad(MOMENTS.CatchBend), rad(MOMENTS.CatchLean))
	local pat = MOMENTS.CatchPat
		* math.sin(2 * math.pi * MOMENTS.CatchPatsPerSecond * moment.seconds)
	local at = MOMENTS.CatchHands
	pose.hands = {
		left = mirrored(at) + Vector3.new(0, math.max(pat, 0), 0),
		right = at + Vector3.new(0, math.max(-pat, 0), 0),
	}
end

-- Writes in `pose` somebody who puts the beast they held as `start` on the ground and stands up again,
-- and returns where it is from where it is held: on its way down, and then on the ground.
function BearerRules.putDown(pose: Pose, moment: Moment, start: Grip): CFrame
	local at = math.clamp(moment.seconds / MOMENTS.DropSeconds, 0, 1)
	local low = math.sin(math.pi * at)
	local down = smooth(2 * at)
	stoop(pose, moment, rad(MOMENTS.DropBend) * low, rad(MOMENTS.DropLean) * low)
	local ground = MOMENTS.DropHands
	pose.hands = {
		left = start.hands.left:Lerp(mirrored(ground), down),
		right = start.hands.right:Lerp(ground, down),
	}
	return start.sway:Lerp(CFrame.new(0, -MOMENTS.DropStuds, 0), down)
end

-- Writes in `pose` somebody whose beast has just woken up: off the ground, bent back and with both arms
-- in the air, less and less until it is over.
function BearerRules.fright(pose: Pose, moment: Moment)
	local at = math.clamp(moment.seconds / MOMENTS.FrightSeconds, 0, 1)
	local fear = 1 - at * at
	local shake = rad(MOMENTS.FrightShake) * fear * math.sin(50 * moment.seconds)
	local arch = rad(MOMENTS.FrightArch) * fear
	stoop(pose, moment, rad(12) * fear, -arch)
	local hop = MOMENTS.FrightHop * math.max(0, math.sin(2 * math.pi * at)) * (1 - moment.moving)
	pose.turns.Root = CFrame.new(0, hop, 0) * pose.turns.Root
	local up = rad(MOMENTS.FrightArms) * fear
	local out, elbow = rad(14), rad(20)
	GaitRules.pump(pose, -1, { swing = up + shake, out = out, elbow = elbow })
	GaitRules.pump(pose, 1, { swing = up - shake, out = out, elbow = elbow })
	pose.hands = nil
end

return BearerRules
