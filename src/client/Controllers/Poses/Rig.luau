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
	-- Whether its axes are those of its part, as in an R15 avatar, and where it is, not turned.
	read isStraight: boolean,
	read socket: CFrame,
	base: CFrame,
	written: CFrame,
	-- Where it was when the pose last became another one.
	from: CFrame,
}

export type Rig = {
	read character: Instance,
	read stiff: boolean,
	read joints: { [JointName]: Joint },
	read legs: Pose.Legs,
	read arms: { read left: LimbRules.Arm, read right: LimbRules.Arm },
	-- How far the change from one pose to the next has gone, from 0 to 1.
	settled: number,
	-- The pose its joints hold whole, by its serial number.
	serial: number?,
}

-- No turn at all.
local REST = CFrame.identity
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
-- An arm of one piece takes this much of the turn its elbow would have.
local ELBOW_SHARE = 0.45
-- A joint keeps less detail of a turn than what was written in it: this near, it is still the same.
local SAME = 1e-3
-- Behind the torso and a little down: where the elbows of an arm that reaches point.
local ELBOWS = Vector3.new(0, -0.3, 1)
-- Under the chin, as shares of the size of the head from its middle, and how far from there the hand is that
-- has a finger at the lips: any nearer it hides the face. Its elbow hangs.
local CHIN, BEFORE = Vector3.new(0, -0.5, -0.5), Vector3.new(0, -0.35, -0.3)
local HANGING = Vector3.new(0.4, -1, 0.3)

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
		isStraight = turned == CFrame.identity,
		socket = CFrame.new(at.C0.Position),
		base = at.Transform,
		written = REST,
		from = at.Transform,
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
		settled = 1,
		serial = nil,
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
-- what is in the joint now.
local function turnJoint(rig: Rig, joint: Joint, turn: CFrame, weight: number): CFrame
	local at = joint.at
	local isSettled = rig.settled >= 1
	if weight <= 0 and isSettled then
		return at.Transform
	end
	local goal = if joint.isStraight then turn else joint.back * turn * joint.turned
	if weight < 1 then
		local now = at.Transform
		-- An animation that rests, or that does not move this joint, leaves here what the pose wrote.
		if not now:FuzzyEq(joint.written, SAME) then
			joint.base = now
		end
		goal = joint.base:Lerp(goal, weight)
	end
	if not isSettled then
		goal = joint.from:Lerp(goal, rig.settled)
	end
	at.Transform = goal
	joint.written = goal
	return goal
end

-- Has the arm on the left, or the other one, reach for `target`, from the root, with the torso at `torso`. Its
-- elbow points to `elbows`, from the torso.
local function reach(
	rig: Rig,
	isLeft: boolean,
	target: Vector3,
	torso: CFrame,
	weight: number,
	elbows: Vector3?
)
	local joints = rig.joints
	local shoulder = if isLeft then joints.LeftShoulder else joints.RightShoulder
	local from = torso * shoulder.socket
	local held = LimbRules.reach(
		if isLeft then rig.arms.left else rig.arms.right,
		from:PointToObjectSpace(target),
		from:VectorToObjectSpace(elbows or ELBOWS)
	)
	turnJoint(rig, shoulder, held.shoulder, weight)
	local elbow = if isLeft then joints.LeftElbow else joints.RightElbow
	if elbow then
		turnJoint(rig, elbow, held.elbow, weight)
	end
end

-- Where the hand under the chin is, from the root, once the neck has turned, with the torso at `torso`.
local function chinOf(rig: Rig, torso: CFrame): Vector3
	local neck = rig.joints.Neck
	local head = neck.at.Part1
	local size = if head then head.Size else Vector3.one
	return torso * neck.c0 * neck.at.Transform * neck.outOf * (CHIN * size + BEFORE)
end

-- Has the arms of `rig` as `pose` says, with the torso at `torso`.
local function writeArms(rig: Rig, pose: Pose.Pose, torso: CFrame, weight: number)
	local joints, turns, hands = rig.joints, pose.turns, pose.hands
	if hands then
		reach(rig, true, hands.left, torso, weight)
		reach(rig, false, hands.right, torso, weight)
	elseif rig.stiff then
		local left = REST:Lerp(turns.LeftElbow, ELBOW_SHARE)
		local right = REST:Lerp(turns.RightElbow, ELBOW_SHARE)
		turnJoint(rig, joints.LeftShoulder, turns.LeftShoulder * left, weight)
		turnJoint(rig, joints.RightShoulder, turns.RightShoulder * right, weight)
	else
		turnJoint(rig, joints.LeftShoulder, turns.LeftShoulder, weight)
		turnJoint(rig, joints.LeftElbow, turns.LeftElbow, weight)
		turnJoint(rig, joints.RightShoulder, turns.RightShoulder, weight)
		turnJoint(rig, joints.RightElbow, turns.RightElbow, weight)
	end
	if pose.lips and hands == nil then
		-- Over what the arm was given above: a joint keeps only the last turn written in it.
		reach(rig, false, chinOf(rig, torso), torso, weight, HANGING)
	end
end

-- Writes `pose` on a body of six pieces: the back is one with the hips.
local function writeStiff(rig: Rig, pose: Pose.Pose, weight: number)
	local joints, turns = rig.joints, pose.turns
	local waist = turns.Waist
	local whole = STIFF_HIPS * turns.Root * waist * STIFF_HIPS:Inverse()
	local body = weight * pose.body
	local root = joints.Root
	local torso = root.c0 * turnJoint(rig, root, whole, body) * root.outOf
	turnJoint(rig, joints.Neck, turns.Neck, body)
	local upright, legs = waist:Inverse(), weight * pose.legs
	turnJoint(rig, joints.LeftHip, upright * turns.LeftHip, legs)
	turnJoint(rig, joints.RightHip, upright * turns.RightHip, legs)
	writeArms(rig, pose, torso, weight)
end

local function writeJointed(rig: Rig, pose: Pose.Pose, weight: number)
	local joints, turns = rig.joints, pose.turns
	local body = weight * pose.body
	local root, waist = joints.Root, joints.Waist
	local hips = root.c0 * turnJoint(rig, root, turns.Root, body) * root.outOf
	local torso = hips * waist.c0 * turnJoint(rig, waist, turns.Waist, body) * waist.outOf
	turnJoint(rig, joints.Neck, turns.Neck, body)
	turnJoint(rig, joints.LeftWrist, turns.LeftWrist, weight)
	turnJoint(rig, joints.RightWrist, turns.RightWrist, weight)
	local legs = weight * pose.legs
	for _, name in LEG_JOINTS do
		turnJoint(rig, joints[name], turns[name], legs)
	end
	writeArms(rig, pose, torso, weight)
end

-- Writes `pose` on the joints of `rig`, covering the animation by `weight`, from 0 to 1. Every step of
-- the simulation, after the animation: what is written before is lost. A pose that covers it all and was
-- written in the step before is only put back: a slow device steps more often than it draws.
function Rig.write(rig: Rig, pose: Pose.Pose, weight: number)
	local isWhole = weight * pose.body * pose.legs * rig.settled >= 1
	if isWhole and rig.serial == pose.serial then
		for _, joint in rig.joints do
			joint.at.Transform = joint.written
		end
		return
	end
	rig.serial = if isWhole then pose.serial else nil
	if rig.stiff then
		writeStiff(rig, pose, weight)
	else
		writeJointed(rig, pose, weight)
	end
end

-- Has the body go from how it is now to the poses written from now on, as `settled` grows to 1.
function Rig.turnOver(rig: Rig)
	for _, joint in rig.joints do
		joint.from = joint.at.Transform
	end
	rig.settled = 0
end

-- Gives the body back to its animation, which writes the joints it moves before the next one is drawn.
-- The rest go to where nobody moves them: what is in them now may be a pose, brought back by the engine
-- when it went over some steps again.
function Rig.release(rig: Rig)
	for _, joint in rig.joints do
		joint.at.Transform = REST
	end
end

return Rig
