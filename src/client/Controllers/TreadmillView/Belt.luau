--!strict
-- Belt: the band a treadmill runs under its runner. That of a model is a block whose picture slides; that
-- of the blocks has marks across it, which go round.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local TreadmillModel = require(ReplicatedStorage.Shared.Types.TreadmillModel)
local SeenPart = require(script.Parent.SeenPart)

export type Belt = {
	read part: BasePart,
	-- How far it runs before it looks the same again, in studs.
	read round: number,
	-- The picture that slides, or the marks.
	read texture: Texture?,
	read marks: { BasePart },
}

-- The marks of a belt of blocks: how many, and the size of each across and along it.
local MARK_COUNT = 6
local MARK_THICKNESS = 0.05
local MARK_DEPTH = 0.3
local MARK_COLOR = Color3.fromRGB(80, 80, 90)

local Belt = {}

-- The belt of a model at `origin`.
function Belt.ofModel(belt: TreadmillModel.Belt, origin: CFrame): Belt
	local part = SeenPart.new("Belt", belt.Size, origin * CFrame.new(belt.Center), Looks.BeltColor)
	local texture = Instance.new("Texture")
	texture.Face = Enum.NormalId.Top
	texture.Texture = belt.TextureId
	texture.StudsPerTileU = belt.Size.X
	texture.StudsPerTileV = belt.Tile
	texture.Parent = part
	return { part = part, round = belt.Tile, texture = texture, marks = {} }
end

-- The belt of a treadmill of blocks at `origin`, on the server's. The marks go in `parent`.
function Belt.ofBlocks(origin: CFrame, parent: Instance): Belt
	local body = Looks.Body
	local size = body.BeltSize
	local at = origin * CFrame.new(0, size.Y / 2, body.BeltShift)
	local part = SeenPart.new("Belt", size, at, Looks.BeltColor)
	local marks: { BasePart } = {}
	for index = 1, MARK_COUNT do
		local shape = Vector3.new(size.X, MARK_THICKNESS, MARK_DEPTH)
		local mark = SeenPart.new(`Mark{index}`, shape, at, MARK_COLOR)
		mark.Parent = parent
		table.insert(marks, mark)
	end
	return { part = part, round = size.Z / MARK_COUNT, texture = nil, marks = marks }
end

-- Shows `belt` once it has run `phase` studs, towards the back of the treadmill (+z).
function Belt.show(belt: Belt, phase: number)
	local texture = belt.texture
	if texture then
		texture.OffsetStudsV = phase % belt.round
		return
	end
	local size, base = belt.part.Size, belt.part.CFrame
	local lift = (size.Y + MARK_THICKNESS) / 2
	for index, mark in belt.marks do
		local along = (belt.round * (index - 0.5) + phase) % size.Z - size.Z / 2
		mark.CFrame = base * CFrame.new(0, lift, along)
	end
end

return Belt
