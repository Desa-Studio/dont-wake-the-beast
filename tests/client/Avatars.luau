--!strict
-- Avatars: bodies with their joints, R15 and R6, for the specs of what moves them. Their parts are plain
-- blocks where the engine puts them on the classic avatars.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

-- A joint: its name, the part it hangs from, the one it moves with that one's size, and where it is on
-- each of them.
type Piece = {
	joint: string,
	from: string,
	to: string,
	size: Vector3,
	c0: CFrame,
	c1: CFrame,
}

local Avatars = {}

local function at(x: number, y: number): CFrame
	return CFrame.new(x, y, 0)
end

-- The hips, the back and the head of an R15 avatar.
local function trunk(): { Piece }
	local pieces: { Piece } = {
		{
			joint = "Root",
			from = "HumanoidRootPart",
			to = "LowerTorso",
			size = Vector3.new(2, 0.4, 1),
			c0 = at(0, -1),
			c1 = at(0, -0.2),
		},
		{
			joint = "Waist",
			from = "LowerTorso",
			to = "UpperTorso",
			size = Vector3.new(2, 1.6, 1),
			c0 = at(0, 0.2),
			c1 = at(0, -0.8),
		},
		{
			joint = "Neck",
			from = "UpperTorso",
			to = "Head",
			size = Vector3.new(1, 1, 1),
			c0 = at(0, 0.8),
			c1 = at(0, -0.5),
		},
	}
	return pieces
end

local function jointed(): { Piece }
	local pieces = trunk()
	for _, side in { "Left", "Right" } do
		local way = if side == "Left" then -1 else 1
		local function add(
			joint: string,
			from: string,
			to: string,
			height: number,
			c0: CFrame,
			c1: CFrame
		)
			table.insert(pieces, {
				joint = side .. joint,
				from = from,
				to = side .. to,
				size = Vector3.new(1, height, 1),
				c0 = c0,
				c1 = c1,
			})
		end
		add("Shoulder", "UpperTorso", "UpperArm", 1.2, at(way, 0.55), at(-way * 0.5, 0.4))
		add("Elbow", `{side}UpperArm`, "LowerArm", 1.1, at(0, -0.33), at(0, 0.26))
		add("Wrist", `{side}LowerArm`, "Hand", 0.3, at(0, -0.5), at(0, 0.12))
		add("Hip", "LowerTorso", "UpperLeg", 1.2, at(way * 0.5, -0.2), at(0, 0.42))
		add("Knee", `{side}UpperLeg`, "LowerLeg", 1.2, at(0, -0.4), at(0, 0.38))
		add("Ankle", `{side}LowerLeg`, "Foot", 0.3, at(0, -0.55), at(0, 0.1))
	end
	return pieces
end

local function stiff(): { Piece }
	local flat = CFrame.Angles(math.rad(-90), 0, math.rad(180))
	local pieces: { Piece } = {
		{
			joint = "RootJoint",
			from = "HumanoidRootPart",
			to = "Torso",
			size = Vector3.new(2, 2, 1),
			c0 = flat,
			c1 = flat,
		},
		{
			joint = "Neck",
			from = "Torso",
			to = "Head",
			size = Vector3.new(2, 1, 1),
			c0 = at(0, 1) * flat,
			c1 = at(0, -0.5) * flat,
		},
	}
	for _, side in { "Left", "Right" } do
		local way = if side == "Left" then -1 else 1
		local turn = CFrame.Angles(0, way * math.rad(90), 0)
		local size = Vector3.new(1, 2, 1)
		table.insert(pieces, {
			joint = `{side} Shoulder`,
			from = "Torso",
			to = `{side} Arm`,
			size = size,
			c0 = at(way, 0.5) * turn,
			c1 = at(-way * 0.5, 0.5) * turn,
		})
		table.insert(pieces, {
			joint = `{side} Hip`,
			from = "Torso",
			to = `{side} Leg`,
			size = size,
			c0 = at(way, -1) * turn,
			c1 = at(way * 0.5, 1) * turn,
		})
	end
	return pieces
end

local function build(
	harness: ClientHarness.Harness,
	userId: number,
	rig: Enum.HumanoidRigType
): Model
	local character = Instance.new("Model")
	character.Name = `Avatar{userId}`
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = rig
	humanoid.Parent = character
	local root = ClientHarness.character(harness, userId, harness.here)
	root.Size = Vector3.new(2, 2, 1)
	root.Parent = character
	for _, piece in if rig == Enum.HumanoidRigType.R6 then stiff() else jointed() do
		local owner = character:FindFirstChild(piece.from) :: BasePart
		local part = Instance.new("Part")
		part.Name = piece.to
		part.Size = piece.size
		part.CFrame = owner.CFrame * piece.c0 * piece.c1:Inverse()
		part.Parent = character
		local joint = Instance.new("Motor6D")
		joint.Name = piece.joint
		joint.C0, joint.C1 = piece.c0, piece.c1
		joint.Part0, joint.Part1 = owner, part
		joint.Parent = part
	end
	character.Parent = harness.serverRoot
	return character
end

-- An R15 character of the player `userId`, where the harness has the local one, with its root anchored.
function Avatars.r15(harness: ClientHarness.Harness, userId: number): Model
	return build(harness, userId, Enum.HumanoidRigType.R15)
end

function Avatars.r6(harness: ClientHarness.Harness, userId: number): Model
	return build(harness, userId, Enum.HumanoidRigType.R6)
end

-- The joint `name` of `character`.
function Avatars.joint(character: Model, name: string): Motor6D
	for _, found in character:GetDescendants() do
		if found:IsA("Motor6D") and found.Name == name then
			return found
		end
	end
	error(`Avatars: {character.Name} has no joint {name}`)
end

-- Where the part named `name` is from the root, with the joints as they are now.
function Avatars.placeOf(character: Model, name: string): CFrame
	if name == "HumanoidRootPart" then
		return CFrame.identity
	end
	for _, joint in character:GetDescendants() do
		local owner = if joint:IsA("Motor6D") then joint.Part0 else nil
		if joint:IsA("Motor6D") and owner and joint.Parent and joint.Parent.Name == name then
			local along = joint.C0 * joint.Transform * joint.C1:Inverse()
			return Avatars.placeOf(character, owner.Name) * along
		end
	end
	error(`Avatars: {character.Name} has no part {name}`)
end

return Avatars
