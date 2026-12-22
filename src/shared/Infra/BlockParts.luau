--!strict
-- BlockParts: makes the parts of what a client draws from the blocks of a Config: a beast or the
-- decoration of a biome.
local BlockTypes = require(script.Parent.Parent.Types.Block)

type Block = BlockTypes.Block

local BlockParts = {}

-- Where `block` goes from the origin of the whole, when the whole is drawn `scale` times as big.
function BlockParts.frameOf(block: Block, scale: number?): CFrame
	local at = CFrame.new(block.Offset * (scale or 1))
	local tilt = block.Tilt
	return if tilt
		then at * CFrame.fromOrientation(math.rad(tilt.X), math.rad(tilt.Y), math.rad(tilt.Z))
		else at
end

-- Returns a part for `block`, without a parent, `scale` times as big and placed as if the origin of
-- the whole were the world's. It is only seen: anchored and out of the way of physics, touches and
-- raycasts. `material` is the one of a block that names none.
function BlockParts.make(block: Block, material: Enum.Material, scale: number?): Part
	local part = Instance.new("Part")
	part.Name = block.Name
	part.Shape = block.Shape or Enum.PartType.Block
	part.Size = block.Size * (scale or 1)
	part.Color = block.Color
	part.Material = block.Material or material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CFrame = BlockParts.frameOf(block, scale)
	return part
end

return BlockParts
