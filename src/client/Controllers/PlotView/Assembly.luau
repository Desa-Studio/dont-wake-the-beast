--!strict
-- Assembly: makes what a look puts on a plot (Config/PlotLooks) as one model: its blocks, with the studs
-- of the map, and its pieces of the map, coloured as the look says. Everything is only seen: anchored and
-- out of the way of physics, touches and raycasts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local Block = require(ReplicatedStorage.Shared.Types.Block)
local PlotLook = require(ReplicatedStorage.Shared.Types.PlotLook)

-- Makes the pieces of the map, and the look of one that the game colours.
export type Maker = {
	read make: (name: string) -> Model?,
	read isComing: (name: string) -> boolean,
	read tint: SurfaceAppearance?,
}

-- How a set is coloured: `owned`, the colour of the plot; with `unlit`, all of it is of that colour.
export type Paint = { read owned: Color3, read unlit: Color3? }

-- A part of a look as it stands, from the origin of the plot. `front` and `back` are where it is along
-- the depth of the plot; a `long` one runs from one to the other.
export type Item = {
	read part: BasePart,
	read size: Vector3,
	read frame: CFrame,
	read front: number,
	read back: number,
	read long: boolean,
}

export type Assembly = {
	read model: Model,
	read origin: CFrame,
	read items: { Item },
	-- Whether a mesh of it was still on its way: it is worth making again later.
	read isLate: boolean,
}

local PLASTIC, NEON = Enum.Material.Plastic, Enum.Material.Neon
local GLOW = "Glow"
-- From this many studs deep, a part is a rail that is drawn out, not one that rises.
local LONG = 20
-- A block smaller than this, in cubic studs, casts no shadow.
local SHADOW_VOLUME = 12

local Assembly = {}

local function itemOf(part: BasePart, frame: CFrame): Item
	local size = part.Size
	local turned = frame:VectorToWorldSpace(size):Abs()
	local isLong = size.Z >= LONG
	-- What rises does so all at once, when its middle is reached.
	local half = if isLong then turned.Z / 2 else 0
	return {
		part = part,
		size = size,
		frame = frame,
		front = frame.Position.Z - half,
		back = frame.Position.Z + half,
		long = isLong,
	}
end

local function addBlock(block: Block.Block, color: Color3, unlit: Color3?, into: { Item })
	local part = BlockParts.make(block, PLASTIC)
	part.Color = unlit or color
	if unlit or part.Material == PLASTIC then
		part.Material = PLASTIC
		part.MaterialVariant = WorldConfig.StudVariant
	end
	local size = block.Size
	part.CastShadow = part.Material ~= NEON and size.X * size.Y * size.Z >= SHADOW_VOLUME
	table.insert(into, itemOf(part, BlockParts.frameOf(block)))
end

-- Colours `part`, of a piece of the map: what glows with `glow` and the rest with `tint`.
local function colour(part: BasePart, tint: Color3?, glow: Color3?, unlit: Color3?, maker: Maker)
	if part.Name == GLOW then
		part.Color = unlit or glow or part.Color
		if unlit then
			part.Material = PLASTIC
		end
		return
	end
	local color = unlit or tint
	if color == nil then
		return
	end
	-- The colours of a mesh multiply this one, over the same studs as its own texture.
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	if look == nil and maker.tint then
		look = maker.tint:Clone()
		look.Parent = part
	end
	if look then
		look.Color = color
	else
		part.Color = color
	end
end

-- Adds the parts of `piece`. Returns whether its mesh is still on its way.
local function addPiece(
	piece: PlotLook.Piece,
	unlit: Color3?,
	maker: Maker,
	into: { Item }
): boolean
	local model = maker.make(piece.Piece)
	if model == nil then
		return maker.isComing(piece.Piece)
	end
	model:ScaleTo(piece.Scale)
	model:PivotTo(CFrame.new(piece.At) * CFrame.Angles(0, math.rad(piece.Turn), 0))
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			colour(part, piece.Tint, piece.Glow, unlit, maker)
			part.Name = `{piece.Piece}{part.Name}`
			part.Parent = nil
			table.insert(into, itemOf(part, part.CFrame))
		end
	end
	model:Destroy()
	return false
end

-- Puts every part of `assembly` where it stands, whole.
function Assembly.settle(assembly: Assembly)
	for _, item in assembly.items do
		item.part.Size = item.size
		item.part.CFrame = assembly.origin * item.frame
	end
end

-- Returns `set` as a model named `name`, without a parent, whole and with its origin on `origin`.
function Assembly.build(
	name: string,
	set: PlotLook.Set,
	origin: CFrame,
	paint: Paint,
	maker: Maker
): Assembly
	local items: { Item } = {}
	for _, block in set.Blocks do
		addBlock(block, block.Color, paint.unlit, items)
	end
	for _, block in set.Owned do
		addBlock(block, paint.owned, paint.unlit, items)
	end
	local isLate = false
	for _, piece in set.Pieces do
		isLate = addPiece(piece, paint.unlit, maker, items) or isLate
	end
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = origin
	local assembly: Assembly = { model = model, origin = origin, items = items, isLate = isLate }
	Assembly.settle(assembly)
	for _, item in items do
		item.part.Parent = model
	end
	return assembly
end

return Assembly
