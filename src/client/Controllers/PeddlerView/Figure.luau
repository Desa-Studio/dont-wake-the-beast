--!strict
-- Figure: the drawing of the night peddler and his cart, from the blocks of Config/PeddlerLooks. It is moved as one
-- piece along his way; his legs, his head, the wheels and the lantern turn on their own. Parts of this client alone, which
-- nothing bumps into.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Looks = require(ReplicatedStorage.Shared.Config.PeddlerLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)

-- What of him changes: where he is, how far he has walked, in studs, how many seconds he has breathed and whether his feet move.
export type Pose = {
	read at: CFrame,
	read walked: number,
	read seconds: number,
	read isWalking: boolean,
}

-- One part, where it rests in him and the joint it turns with.
type Piece = { read part: Part, read rest: CFrame, read joint: string }

export type Figure = {
	read model: Model,
	-- Puts him in `pose`; with `whole` all of it, which he needs when he moves, and else only what breathes.
	read place: (pose: Pose, whole: boolean) -> (),
	-- Has `cover`, one of PeddlerLooks.Covers, seen through as much as `share`, from 0 to 1.
	read fade: (cover: string, share: number) -> (),
}

local MODEL_NAME = "Peddler"
local GLASS = 0.35
-- The joints that move while he stands.
local BREATHES: { [string]: true } =
	{ Sam = true, Head = true, Arms = true, Bubble = true, Lantern = true }
table.freeze(BREATHES)
-- The joints of his cart: the others are his.
local CART: { [string]: true } =
	{ Wagon = true, WheelFront = true, WheelBack = true, Lantern = true }
table.freeze(CART)

local Figure = {}

-- `turn` around `pivot`.
local function around(pivot: Vector3, turn: CFrame): CFrame
	return CFrame.new(pivot) * turn * CFrame.new(-pivot)
end

local function turnOf(name: string, x: number, z: number): CFrame
	return around(Looks.Joints[name].Pivot, CFrame.Angles(math.rad(x), 0, math.rad(z)))
end

-- How far in his breath he is, from 0, empty, to 1.
local function breathOf(seconds: number): number
	return 0.5 - 0.5 * math.cos(seconds * 2 * math.pi / Looks.BreathSeconds)
end

-- Where each joint of him is in `pose`, from where it rests.
local function jointsOf(pose: Pose): { [string]: CFrame }
	local stride = pose.walked * 2 * math.pi / Looks.StrideStuds
	local swing = if pose.isWalking then math.sin(stride) else 0
	local breath = breathOf(pose.seconds)
	local sam = CFrame.new(0, 0.18 * math.abs(swing), 0)
		* turnOf("Sam", 0, Looks.SwayDegrees * swing)
	local head = sam * turnOf("Head", -Looks.NodDegrees * (1 - breath), Looks.SwayDegrees * swing)
	-- The wheels go backwards over the ground, whose front is -Z.
	local roll = -math.deg(pose.walked / Looks.WheelRadius)
	local lantern = math.sin(pose.seconds * 2 * math.pi / Looks.LanternSeconds)
	return {
		Wagon = CFrame.identity,
		WheelFront = turnOf("WheelFront", roll, 0),
		WheelBack = turnOf("WheelBack", roll, 0),
		Lantern = turnOf("Lantern", 0, Looks.LanternDegrees * lantern),
		Sam = sam,
		Head = head,
		Bubble = head,
		Arms = sam * turnOf("Arms", 3 * breath, 0),
		LegLeft = turnOf("LegLeft", Looks.LegDegrees * swing, 0),
		LegRight = turnOf("LegRight", -Looks.LegDegrees * swing, 0),
	}
end

-- The parts of him, in `model`, with the light of the lantern and the glass of the bubble.
local function buildPieces(model: Model): { Piece }
	local pieces: { Piece } = {}
	for name, joint in Looks.Joints do
		for _, block in joint.Blocks do
			local part = BlockParts.make(block, Enum.Material.Plastic)
			if part.Material == Enum.Material.Plastic then
				part.MaterialVariant = WorldConfig.StudVariant
			end
			if name == "Bubble" then
				part.Material, part.Transparency = Enum.Material.Glass, GLASS
				part.CastShadow = false
			elseif block.Name == "Flame" then
				local light = Instance.new("PointLight")
				light.Color, light.Range = Looks.Light.Color, Looks.Light.Range
				light.Brightness = Looks.Light.Brightness
				light.Parent = part
			end
			part.Parent = model
			table.insert(pieces, { part = part, rest = BlockParts.frameOf(block), joint = name })
		end
	end
	return pieces
end

-- Blows the bubble of `pieces` as he breathes out: it grows from his nose.
local function blow(pieces: { Piece }, seconds: number)
	local pivot = Looks.Joints.Bubble.Pivot
	local grown = Looks.BubbleLeast + (1 - Looks.BubbleLeast) * (1 - breathOf(seconds))
	for index, piece in pieces do
		if piece.joint == "Bubble" then
			local block = Looks.Joints.Bubble.Blocks[1]
			piece.part.Size = block.Size * grown
			local rest = CFrame.new(pivot:Lerp(block.Offset, grown))
			pieces[index] = { part = piece.part, rest = rest, joint = piece.joint }
		end
	end
end

-- Builds him, without a parent yet; whoever does owns the model.
function Figure.new(): Figure
	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	local pieces = buildPieces(model)
	return table.freeze({
		model = model,
		place = function(pose: Pose, whole: boolean)
			blow(pieces, pose.seconds)
			local joints = jointsOf(pose)
			local parts: { BasePart }, places: { CFrame } = {}, {}
			for _, piece in pieces do
				if whole or BREATHES[piece.joint] then
					table.insert(parts, piece.part)
					table.insert(places, pose.at * joints[piece.joint] * piece.rest)
				end
			end
			Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		end,
		fade = function(cover: string, share: number)
			for _, piece in pieces do
				if (CART[piece.joint] == true) == (cover == "Wagon") then
					piece.part.LocalTransparencyModifier = share
				end
			end
		end,
	})
end

return Figure
