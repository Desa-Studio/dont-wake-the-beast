--!strict
-- Rig: the joints of one character, R15 or R6, and how a pose is written on them, on this client
-- alone. The animation of the avatar goes on under the pose, which covers it as much as its weight says,
-- and has the body back when the rig is released. R15 joints are AnimationConstraints or, in an older
-- avatar, Motor6Ds: both have C0, C1 and Transform.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LimbRules = require(ReplicatedStorage.Shared.Rules.LimbRules)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)

type JointName = Pose.JointName

-- One joint: how its own axes are turned from those of its part, what the animation last wrote in it
-- and what the pose did.
type Joint = {
	read at: Motor6D,
	read c0: CFrame,
	read outOf: CFrame,
	read turned: CFrame,
	read back: CFrame,
	base: CFrame,
	written: CFrame?,
}

export type Rig = {
	read character: Instance,
	read stiff: boolean,
	read joints: { [JointName]: Joint },
	read legs: Pose.Legs,
	read arms: { read left: LimbRules.Arm, read right: LimbRules.Arm },
}

-- The joints of an R6 avatar by the name of what they move in an R15 one.
local STIFF: { [string]: JointName } = {
	RootJoint = "Root",
	Neck = "Neck",
	["Left Shoulder"] = "LeftShoulder",
	["Right Shoulder"] = "RightShoulder",
	["Left Hip"] = "LeftHip",
	["Right Hip"] = "RightHip",
}
table.freeze(STIFF)
local JOINTED: { JointName } = {
	"Root",
	"Waist",
	"Neck",
	"LeftShoulder",
	"LeftElbow",
	"LeftWrist",
	"RightShoulder",
	"RightElbow",
	"RightWrist",
	"LeftHip",
	"LeftKnee",
	"LeftAnkle",
	"RightHip",
	"RightKnee",
	"RightAnkle",
}
table.freeze(JOINTED)
local LEG_JOINTS: { JointName } = {
	"LeftHip",
	"LeftKnee",
	"LeftAnkle",
	"RightHip",
	"RightKnee",
	"RightAnkle",
}
table.freeze(LEG_JOINTS)
-- An R6 body turns about its middle: the hips, about which a pose turns it, are this far under it.
local STIFF_HIPS = CFrame.new(0, -1, 0)
-- An arm or a leg of one piece takes this much of the turn its elbow or its knee would have.
local ELBOW_SHARE, KNEE_SHARE = 0.45, 0.3
-- Behind the torso and a little down: where the elbows of an arm that reaches point.
local ELBOWS = Vector3.new(0, -0.3, 1)

-- No turn at all.
local REST = CFrame.identity

local Rig = {}

local function jointOf(found: Instance): Joint
	-- Reason: an AnimationConstraint has the C0, C1 and Transform of the Motor6D it replaces.
	local at = (found :: any) :: Motor6D
	local turned = at.C0.Rotation
	return {
		at = at,
		c0 = at.C0,
		outOf = at.C1:Inverse(),
		turned = turned,
		back = turned:Inverse(),
		base = at.Transform,
		written = nil,
	}
end

-- Every joint of `character` that a pose moves, or nil when one is missing: it is still coming in, or it
-- is not a body this knows.
local function findJoints(character: Instance, stiff: boolean): { [JointName]: Joint }?
	local joints: { [JointName]: Joint } = {}
	local found: { [string]: Instance } = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			found[item.Name] = item
		end
	end
	if stiff then
		for name, joint in STIFF do
			local item = found[name]
			if item == nil then
				return nil
			end
			joints[joint] = jointOf(item)
		end
		return joints
	end
	for _, name in JOINTED do
		local item = found[name]
		if item == nil then
			return nil
		end
		joints[name] = jointOf(item)
	end
	return joints
end

-- Half the height of the part `joint` moves: how far its end is from its middle.
local function halfOf(joint: Joint): number
	local part = joint.at.Part1
	return if part then part.Size.Y / 2 else 0
end

-- The end of the part `joint` moves, from that joint.
local function tipOf(joint: Joint): Vector3
	return joint.turned * (joint.outOf * Vector3.new(0, -halfOf(joint), 0))
end

-- From `joint` to `next`, which hangs from the part it moves.
local function boneOf(joint: Joint, next: Joint): Vector3
	return joint.outOf * next.c0.Position
end

local function legsOf(joints: { [JointName]: Joint }, stiff: boolean): Pose.Legs
	if stiff then
		return { thigh = tipOf(joints.LeftHip).Magnitude, shin = 0 }
	end
	local ankle = joints.LeftAnkle
	local sole = -(ankle.outOf * Vector3.new(0, -halfOf(ankle), 0)).Y
	return {
		thigh = -boneOf(joints.LeftHip, joints.LeftKnee).Y,
		shin = -boneOf(joints.LeftKnee, ankle).Y + sole,
	}
end

local function armOf(joints: { [JointName]: Joint }, side: string, stiff: boolean): LimbRules.Arm
	-- Reason: `side` is one of the two literals below, so both names are those of joints.
	local shoulder = joints[`{side}Shoulder` :: any]
	if stiff then
		return { upper = tipOf(shoulder), lower = nil }
	end
	local elbow, wrist = joints[`{side}Elbow` :: any], joints[`{side}Wrist` :: any]
	-- To the middle of the hand, which is what holds things.
	return {
		upper = boneOf(shoulder, elbow),
		lower = boneOf(elbow, wrist) + wrist.outOf.Position,
	}
end

-- The rig of `character`, or nil while it has not all the joints of an R15 or an R6 avatar.
function Rig.take(character: Instance): Rig?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return nil
	end
	local stiff = humanoid.RigType == Enum.HumanoidRigType.R6
	local joints = findJoints(character, stiff)
	if joints == nil then
		return nil
	end
	return {
		character = character,
		stiff = stiff,
		joints = joints,
		legs = legsOf(joints, stiff),
		arms = {
			left = armOf(joints, "Left", stiff),
			right = armOf(joints, "Right", stiff),
		},
	}
end

-- Whether `rig` still is that of `character`: not after a respawn, nor once its avatar changed a part
-- or its size.
function Rig.isOf(rig: Rig, character: Instance): boolean
	if rig.character ~= character then
		return false
	end
	for _, joint in rig.joints do
		local at = joint.at
		if not at:IsDescendantOf(character) or at.C0 ~= joint.c0 then
			return false
		end
	end
	return true
end

-- Turns `joint` as `turn` says, along the axes of its part, over what the animation has it at. Returns
-- where the part it moves is from the part it hangs from.
local function turnJoint(joint: Joint, turn: CFrame, weight: number): CFrame
	local at = joint.at
	local now = at.Transform
	-- An animation that rests, or that does not move this joint, leaves here what the pose wrote.
	if now ~= joint.written then
		joint.base = now
	end
	local nextTransform = joint.base:Lerp(joint.back * turn * joint.turned, weight)
	at.Transform = nextTransform
	joint.written = at.Transform
	return joint.c0 * nextTransform * joint.outOf
end

-- Has the arm `side` reach for `target`, from the root, with the torso at `torso`.
local function reach(
	rig: Rig,
	side: "Left" | "Right",
	target: Vector3,
	torso: CFrame,
	weight: number
)
	local joints = rig.joints
	local isLeft = side == "Left"
	local shoulder = if isLeft then joints.LeftShoulder else joints.RightShoulder
	local from = torso * CFrame.new(shoulder.c0.Position)
	local held = LimbRules.reach(
		if isLeft then rig.arms.left else rig.arms.right,
		from:PointToObjectSpace(target),
		from:VectorToObjectSpace(ELBOWS)
	)
	turnJoint(shoulder, held.shoulder, weight)
	local elbow = if isLeft then joints.LeftElbow else joints.RightElbow
	if elbow then
		turnJoint(elbow, held.elbow, weight)
	end
end

-- Has the arms of `rig` as `pose` says, with the torso at `torso`.
local function writeArms(rig: Rig, pose: Pose.Pose, torso: CFrame, weight: number)
	local joints, turns, hands = rig.joints, pose.turns, pose.hands
	if hands then
		reach(rig, "Left", hands.left, torso, weight)
		reach(rig, "Right", hands.right, torso, weight)
	elseif rig.stiff then
		local left = REST:Lerp(turns.LeftElbow, ELBOW_SHARE)
		local right = REST:Lerp(turns.RightElbow, ELBOW_SHARE)
		turnJoint(joints.LeftShoulder, turns.LeftShoulder * left, weight)
		turnJoint(joints.RightShoulder, turns.RightShoulder * right, weight)
	else
		turnJoint(joints.LeftShoulder, turns.LeftShoulder, weight)
		turnJoint(joints.LeftElbow, turns.LeftElbow, weight)
		turnJoint(joints.RightShoulder, turns.RightShoulder, weight)
		turnJoint(joints.RightElbow, turns.RightElbow, weight)
	end
end

-- Writes `pose` on a body of six pieces: the back is one with the hips, and a leg takes part of what its
-- knee would bend.
local function writeStiff(rig: Rig, pose: Pose.Pose, weight: number)
	local joints, turns = rig.joints, pose.turns
	local waist = turns.Waist
	local body = STIFF_HIPS * turns.Root * waist * STIFF_HIPS:Inverse()
	local torso = turnJoint(joints.Root, body, weight)
	turnJoint(joints.Neck, turns.Neck, weight)
	local upright, legs = waist:Inverse(), weight * pose.legs
	local left = REST:Lerp(turns.LeftKnee, KNEE_SHARE)
	local right = REST:Lerp(turns.RightKnee, KNEE_SHARE)
	turnJoint(joints.LeftHip, upright * turns.LeftHip * left, legs)
	turnJoint(joints.RightHip, upright * turns.RightHip * right, legs)
	writeArms(rig, pose, torso, weight)
end

local function writeJointed(rig: Rig, pose: Pose.Pose, weight: number)
	local joints, turns = rig.joints, pose.turns
	local hips = turnJoint(joints.Root, turns.Root, weight)
	local torso = hips * turnJoint(joints.Waist, turns.Waist, weight)
	turnJoint(joints.Neck, turns.Neck, weight)
	turnJoint(joints.LeftWrist, turns.LeftWrist, weight)
	turnJoint(joints.RightWrist, turns.RightWrist, weight)
	local legs = weight * pose.legs
	for _, name in LEG_JOINTS do
		turnJoint(joints[name], turns[name], legs)
	end
	writeArms(rig, pose, torso, weight)
end

-- Writes `pose` on the joints of `rig`, covering the animation by `weight`, from 0 to 1. Every step of
-- the simulation, after the animation: what is written before is lost.
function Rig.write(rig: Rig, pose: Pose.Pose, weight: number)
	if rig.stiff then
		writeStiff(rig, pose, weight)
	else
		writeJointed(rig, pose, weight)
	end
end

-- Gives the body back to its animation.
function Rig.release(rig: Rig)
	for _, joint in rig.joints do
		if joint.written and joint.at.Transform == joint.written then
			joint.at.Transform = joint.base
		end
		joint.written = nil
	end
end

return Rig
