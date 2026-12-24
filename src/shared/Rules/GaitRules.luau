--!strict
-- GaitRules: the legs and the arms of a body that walks or runs, for the poses of PoseRules and of
-- BearerRules (spec 005, decision D10): how a step goes round and how high it holds the body.
local Pose = require(script.Parent.Parent.Types.Pose)
local LimbRules = require(script.Parent.LimbRules)

type Pose = Pose.Pose
type Legs = Pose.Legs

-- How a leg goes round, in radians: how far it swings each way, how much its knee folds on the way
-- forward, how bent it is all the time and how far it is to its side.
export type Gait = {
	read swing: number,
	read flex: number,
	read bend: number,
	read apart: number?,
}

-- A body on its way: `phase` in radians of a whole step of both legs, how its hips are turned and how
-- far off the ground it hops.
export type Walk = {
	read phase: number,
	read gait: Gait,
	read legs: Legs,
	read hips: CFrame,
	read up: number,
}

-- An arm that pumps, in radians: how far forward it is, how far out and how bent its elbow is.
export type Pump = { read swing: number, read out: number, read elbow: number }

type LegJoints = {
	read hip: Pose.JointName,
	read knee: Pose.JointName,
	read ankle: Pose.JointName,
	-- 1 for the leg on the right, -1 for the left one.
	read side: number,
}

-- The sway of a tired runner takes two whole steps: a phase goes round after them.
local ROUND = 4 * math.pi
-- When, in its way forward, a knee folds the most, and how sharply.
local FOLD_AT, FOLD_SHARP = 0.45, 1.4
-- How much of its turn a foot takes back: nearly all while it is on the ground, little in the air.
local FLAT, LOOSE = 0.85, 0.25
-- How much of what a knee folds a leg of one piece turns back, and from how wide a swing on it walks.
local STIFF_FOLD, STRIDING = 0.3, math.rad(15)
local LEFT_LEG: LegJoints = { hip = "LeftHip", knee = "LeftKnee", ankle = "LeftAnkle", side = -1 }
local RIGHT_LEG: LegJoints =
	{ hip = "RightHip", knee = "RightKnee", ankle = "RightAnkle", side = 1 }

local GaitRules = {}

-- What `range` gives `at` a share, from 0 to 1, of the way between its two numbers.
function GaitRules.mix(range: { read [number]: number }, at: number): number
	return range[1] + (range[2] - range[1]) * at
end

-- `phase` once `seconds` have gone by at `cadence` steps per second.
function GaitRules.advance(phase: number, cadence: number, seconds: number): number
	return (phase + 2 * math.pi * cadence * seconds) % ROUND
end

-- Turns the joints of the leg `hip`, `knee` and `ankle` as `gait` has them at `phase`, whatever the
-- hips of the body do. Returns how deep its sole is.
local function swingLeg(pose: Pose, joints: LegJoints, phase: number, walk: Walk): number
	local gait, legs = walk.gait, walk.legs
	local forward = math.max(0, math.cos(phase + FOLD_AT)) ^ FOLD_SHARP
	local hip = gait.swing * math.sin(phase)
	local knee = 0
	if legs.shin > 0 then
		hip += gait.bend
		knee = -(gait.flex * forward + 2 * gait.bend)
	else
		-- Without knees, a leg that comes forward stays a little back, and who crouches has one leg in
		-- front of the other.
		local still = math.max(0, 1 - gait.swing / STRIDING)
		hip += joints.side * gait.bend * still - STIFF_FOLD * gait.flex * forward
	end
	local turns = pose.turns
	turns[joints.hip] = turns.Root.Rotation:Inverse()
		* CFrame.Angles(0, 0, joints.side * (gait.apart or 0))
		* CFrame.Angles(hip, 0, 0)
	turns[joints.knee] = CFrame.Angles(knee, 0, 0)
	local flat = FLAT + (LOOSE - FLAT) * forward
	turns[joints.ankle] = CFrame.Angles(-flat * (hip + knee), 0, 0)
	return LimbRules.depth(legs, hip, knee)
end

-- Moves both legs as `walk` says and puts the body as high as the leg that reaches deeper holds it.
function GaitRules.walk(pose: Pose, walk: Walk)
	local legs, turns = walk.legs, pose.turns
	turns.Root = walk.hips
	local left = swingLeg(pose, LEFT_LEG, walk.phase, walk)
	local right = swingLeg(pose, RIGHT_LEG, walk.phase + math.pi, walk)
	local drop = legs.thigh + legs.shin - math.max(left, right)
	turns.Root = CFrame.new(0, walk.up - drop, 0) * walk.hips
	pose.legs = 1
end

-- Has the arm of `side`, -1 for the left one, pump.
function GaitRules.pump(pose: Pose, side: number, arm: Pump)
	local out = side * arm.out
	local shoulder = CFrame.Angles(arm.swing, 0, 0) * CFrame.Angles(0, out, out)
	local bend = CFrame.Angles(arm.elbow, 0, 0)
	if side < 0 then
		pose.turns.LeftShoulder, pose.turns.LeftElbow = shoulder, bend
	else
		pose.turns.RightShoulder, pose.turns.RightElbow = shoulder, bend
	end
end

return GaitRules
