--!strict
-- SneakRules: who goes on tiptoe by a sleeping beast and who asks for silence (spec 007, A1), and how
-- their bodies are held. The poses are written in the one they are given.
local Poses = require(script.Parent.Parent.Config.Poses)
local Pose = require(script.Parent.Parent.Types.Pose)
local GaitRules = require(script.Parent.GaitRules)

type Pose = Pose.Pose

-- Somebody by a sleeping beast: `phase` in radians of a whole step of both legs, `seconds` since they are
-- held like this and `moving` from 0, standing, to 1, walking.
export type Stance = {
	read phase: number,
	read seconds: number,
	read moving: number,
	read legs: Pose.Legs,
}

local SNEAK = Poses.Sneak
local rad, mix = math.rad, GaitRules.mix
-- The hips take this share of the lean of the body, and the back the rest.
local HIP_SHARE = 0.4
-- How much of the lean the head takes back, to look ahead.
local HEAD_SHARE = 0.9

local SneakRules = {}

-- Whether somebody `gap` studs from the nearest sleeping beast goes on tiptoe, having done so already or
-- not (`was`): they go at `pace`, in studs per second, and walk at `walk` when they do not run.
function SneakRules.sneaks(was: boolean, gap: number, pace: number, walk: number): boolean
	local reach = if was then SNEAK.LeaveStuds else SNEAK.NearStuds
	return gap <= reach and pace <= walk * SNEAK.RunShare
end

-- Whether somebody who has stood by a sleeping beast for `still` seconds asks for silence now.
function SneakRules.hushes(still: number): boolean
	local since = still - SNEAK.StillSeconds
	return since >= 0 and since % SNEAK.HushEvery < SNEAK.HushSeconds
end

-- The steps per second of somebody who tiptoes at `pace` studs per second.
function SneakRules.cadence(pace: number): number
	return math.min(pace / (SNEAK.Stride + SNEAK.StridePerSpeed * pace), SNEAK.MaxCadence)
end

-- How much of a pose that would cover the body by `weight` shows, for who asked for less motion or not.
function SneakRules.shown(weight: number, lessMotion: boolean): number
	return if lessMotion then weight * SNEAK.LessMotion else weight
end

-- Holds the legs and the back of `pose` crouched, with the knees bent by `bend` and the back by `lean`,
-- on the tips of the toes.
local function crouch(pose: Pose, stance: Stance, bend: number, lean: number)
	local moving, legs, turns = stance.moving, stance.legs, pose.turns
	local step = math.sin(stance.phase) * moving
	GaitRules.walk(pose, {
		phase = stance.phase,
		gait = {
			swing = rad(SNEAK.Swing) * moving,
			flex = rad(SNEAK.Flex) * moving,
			bend = bend,
		},
		legs = legs,
		hips = CFrame.Angles(-lean * HIP_SHARE, 0, 0),
		up = SNEAK.Hop * step * step + (if legs.shin > 0 then SNEAK.Rise else 0),
	})
	-- A leg of one piece has no ankle: its heel stays down.
	local heel = CFrame.Angles(-rad(SNEAK.Heel), 0, 0)
	turns.LeftAnkle *= heel
	turns.RightAnkle *= heel
	turns.Waist = CFrame.Angles(-lean * (1 - HIP_SHARE), 0, 0)
	pose.hands, pose.body = nil, 1
end

-- Writes in `pose` somebody on tiptoe: bent forward, with the hands hanging before the chest, and looking
-- to both sides while they stand.
function SneakRules.sneak(pose: Pose, stance: Stance)
	local lean = rad(SNEAK.Lean)
	crouch(pose, stance, rad(mix(SNEAK.Bend, stance.moving)), lean)
	local turns = pose.turns
	local look = rad(SNEAK.Look)
		* (1 - stance.moving)
		* math.sin(2 * math.pi * SNEAK.LooksPerSecond * stance.seconds)
	turns.Neck = CFrame.Angles(lean * HEAD_SHARE, 0, 0) * CFrame.Angles(0, look, 0)
	local swing = rad(SNEAK.ArmSwing) * math.sin(stance.phase) * stance.moving
	local arm, out, elbow = rad(SNEAK.Arm), rad(SNEAK.ArmOut), rad(SNEAK.Elbow)
	GaitRules.pump(pose, -1, { swing = arm - swing, out = out, elbow = elbow })
	GaitRules.pump(pose, 1, { swing = arm + swing, out = out, elbow = elbow })
	local hanging = CFrame.Angles(-rad(SNEAK.Wrist), 0, 0)
	turns.LeftWrist, turns.RightWrist = hanging, hanging
	pose.lips = false
end

-- Writes in `pose` somebody who stands and asks for silence, with a finger at the lips.
function SneakRules.hush(pose: Pose, stance: Stance)
	local lean = rad(SNEAK.HushLean)
	crouch(pose, stance, rad(SNEAK.HushBend), lean)
	local turns = pose.turns
	turns.Neck = CFrame.Angles(lean * HEAD_SHARE, 0, 0)
	local arm = rad(SNEAK.HushArm)
	GaitRules.pump(pose, -1, { swing = -arm * HIP_SHARE, out = arm, elbow = arm })
	turns.LeftWrist, turns.RightWrist = CFrame.identity, CFrame.identity
	pose.lips = true
end

return SneakRules
