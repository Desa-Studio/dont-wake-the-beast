--!strict
-- Arms: has the arms of a character hold the beast it carries (decision D100), on this client alone.
-- An R15 avatar reaches with the engine's inverse kinematics, one IKControl per hand. The arms of
-- an R6 avatar are one piece each, which IKControl does not move: their shoulders are turned after
-- its animation. Follow takes the arms of each carrier and lets go of them; what is put in the
-- character goes with them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local HoldRules = require(ReplicatedStorage.Shared.Rules.HoldRules)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

-- The arms of one character while they hold a beast.
export type Arms = {
	read character: Instance,
	-- The root and what moves: an avatar that changes one of these needs its arms taken again.
	read parts: { BasePart },
	-- Where each hand goes, on the root of the character.
	read left: Attachment,
	read right: Attachment,
	read trove: Packages.Trove,
}

-- The shoulder of an R6 arm, where its end is from the joint while it is not turned, and where the
-- hand goes.
type Shoulder = { joint: Motor6D, tip: Vector3, target: Attachment }

local LOOK = BeastLook.Hold

local Arms = {}

local function partOf(character: Instance, name: string): BasePart?
	local part = character:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part else nil
end

local function jointOf(owner: BasePart, name: string): Motor6D?
	local joint = owner:FindFirstChild(name)
	return if joint and joint:IsA("Motor6D") then joint else nil
end

local function mark(trove: Packages.Trove, root: BasePart, name: string): Attachment
	local made: Attachment = trove:Add(Instance.new("Attachment"))
	made.Name = name
	made.Parent = root
	return made
end

-- Has `hand`, that of `side`, reach its place with the arm that starts at `upper`. Without a Pole:
-- one under the elbow drags the hand 0.6 studs along the beast at every step.
local function reachWith(arms: Arms, side: string, upper: BasePart, hand: BasePart)
	local control: IKControl = arms.trove:Add(Instance.new("IKControl"))
	control.Name = `Hold{side}`
	control.Type = Enum.IKControlType.Position
	control.SmoothTime = LOOK.SmoothTime
	control.ChainRoot = upper
	control.EndEffector = hand
	control.Target = if side == "Left" then arms.left else arms.right
	control.Parent = arms.character:FindFirstChildOfClass("Humanoid")
end

-- Has each arm of `shoulders` point at its target after every animation. `hip` joins the torso to
-- the root.
local function turnWith(arms: Arms, hip: Motor6D, shoulders: { Shoulder })
	local function turn()
		debug.profilebegin("CarryArms")
		local torso = hip.C0 * hip.Transform * hip.C1:Inverse()
		for _, shoulder in shoulders do
			local joint = shoulder.joint
			joint.Transform =
				HoldRules.aim(torso * joint.C0, shoulder.tip, shoulder.target.Position)
		end
		debug.profileend()
	end
	-- Under Server Authority animations run in the fixed step, after PreSimulation: what is written
	-- there is lost (measured in R001-T113).
	if Workspace.AuthorityMode == Enum.AuthorityMode.Server then
		arms.trove:Add(RunService:BindToSimulation(turn))
	else
		arms.trove:Connect(RunService.PreSimulation, turn)
	end
	-- An animation only writes the joints it moves: any other shoulder would stay turned.
	arms.trove:Add(function()
		for _, shoulder in shoulders do
			shoulder.joint.Transform = CFrame.identity
		end
	end)
end

-- The parts of the arms of an R15 `character`, each upper arm before its hand, or nil.
local function jointedParts(character: Instance): { BasePart }?
	local leftUpper, leftHand = partOf(character, "LeftUpperArm"), partOf(character, "LeftHand")
	local rightUpper, rightHand = partOf(character, "RightUpperArm"), partOf(character, "RightHand")
	if leftUpper and leftHand and rightUpper and rightHand then
		return { leftUpper, leftHand, rightUpper, rightHand }
	end
	return nil
end

-- The hip and the two shoulders of an R6 `character`, or nil for each one it has not.
local function stiffJoints(character: Instance, root: BasePart): (Motor6D?, Motor6D?, Motor6D?)
	local torso = partOf(character, "Torso")
	if torso == nil then
		return nil, nil, nil
	end
	return jointOf(root, "RootJoint"),
		jointOf(torso, "Left Shoulder"),
		jointOf(torso, "Right Shoulder")
end

local function shoulderOf(joint: Motor6D, arm: BasePart, target: Attachment): Shoulder
	local tip = joint.C1:PointToObjectSpace(Vector3.new(0, -arm.Size.Y / 2, 0))
	return { joint = joint, tip = tip, target = target }
end

local function newArms(character: Instance, root: BasePart, parts: { BasePart }): Arms
	local trove = Trove.new()
	table.insert(parts, root)
	return {
		character = character,
		parts = parts,
		left = mark(trove, root, "HoldLeftHand"),
		right = mark(trove, root, "HoldRightHand"),
		trove = trove,
	}
end

-- Takes the arms of `character` until `release`; `reach` says where the hands go. nil when it has no
-- arms to move: the beast is held close all the same.
function Arms.take(character: Instance): Arms?
	local root = partOf(character, "HumanoidRootPart")
	if root == nil or character:FindFirstChildOfClass("Humanoid") == nil then
		return nil
	end
	local jointed = jointedParts(character)
	if jointed then
		local arms = newArms(character, root, jointed)
		reachWith(arms, "Left", jointed[1], jointed[2])
		reachWith(arms, "Right", jointed[3], jointed[4])
		return arms
	end
	local hip, left, right = stiffJoints(character, root)
	local leftArm, rightArm = partOf(character, "Left Arm"), partOf(character, "Right Arm")
	if hip and left and right and leftArm and rightArm then
		local arms = newArms(character, root, { leftArm, rightArm })
		turnWith(arms, hip, {
			shoulderOf(left, leftArm, arms.left),
			shoulderOf(right, rightArm, arms.right),
		})
		return arms
	end
	return nil
end

-- Has the hands go to `left` and `right`, from the root of the character.
function Arms.reach(arms: Arms, left: Vector3, right: Vector3)
	arms.left.Position = left
	arms.right.Position = right
end

-- Whether `arms` still are the arms of `character`: not after it respawned or changed its avatar.
function Arms.areOf(arms: Arms, character: Instance?): boolean
	if arms.character ~= character then
		return false
	end
	for _, part in arms.parts do
		if part.Parent ~= character then
			return false
		end
	end
	return true
end

-- Gives the arms back to the animation, and leaves nothing of the hold in the character.
function Arms.release(arms: Arms)
	arms.trove:Destroy()
end

return Arms
