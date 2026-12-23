--!strict
-- BlockKit: what the looks of SpeciesLooks are written with: the kinds of block and
-- the look of a species.
local BlockTypes = require(script.Parent.Parent.Types.Block)

type Block = BlockTypes.Block

-- The look of one species: its blocks, with at least one in neon `Accent`. The first block is its
-- body, which carries the band of a mutation.
export type SpeciesLook = { read Blocks: { Block }, read Accent: Color3 }

-- What a copy of a block changes of it.
type Changes = {
	read Name: string?,
	read Size: Vector3?,
	read Offset: Vector3?,
	read Tilt: Vector3?,
	read Material: Enum.Material?,
}

local BlockKit = {}

local function changed(block: Block, changes: Changes): Block
	return table.freeze({
		Name = changes.Name or block.Name,
		Size = changes.Size or block.Size,
		Offset = changes.Offset or block.Offset,
		Color = block.Color,
		Material = changes.Material or block.Material,
		Shape = block.Shape,
		Tilt = changes.Tilt or block.Tilt,
	})
end

-- A block.
function BlockKit.block(name: string, size: Vector3, offset: Vector3, color: Color3): Block
	return table.freeze({ Name = name, Size = size, Offset = offset, Color = color })
end

-- A wedge: as high as its size at the back (+Z) and down to nothing at the front.
function BlockKit.wedge(name: string, size: Vector3, offset: Vector3, color: Color3): Block
	return table.freeze({
		Name = name,
		Size = size,
		Offset = offset,
		Color = color,
		Shape = Enum.PartType.Wedge,
	})
end

-- `block` turned by `x`, `y` and `z` degrees: raises its front, turns it to its left, rolls it.
function BlockKit.turned(block: Block, x: number, y: number, z: number): Block
	return changed(block, { Tilt = Vector3.new(x, y, z) })
end

-- `block` in neon. The engine lights neon to about twice its colour, so an accent is written dark or
-- it burns out to white. Its colour must be the accent of its look for a mutation to take it.
function BlockKit.glow(block: Block): Block
	return changed(block, { Material = Enum.Material.Neon })
end

-- `block` on side `side` of the beast, -1 for the left and 1 for the right: it is written for the right.
local function mirrored(block: Block, side: number): Block
	local tilt = block.Tilt
	return changed(block, {
		Name = (if side < 0 then "Left" else "Right") .. block.Name,
		Offset = block.Offset * Vector3.new(side, 1, 1),
		Tilt = if tilt then tilt * Vector3.new(1, side, side) else nil,
	})
end

-- A look of `blocks` and of `paired`, those it has on both sides, written for the right one.
function BlockKit.look(blocks: { Block }, paired: { Block }, accent: Color3): SpeciesLook
	for _, block in paired do
		table.insert(blocks, mirrored(block, -1))
		table.insert(blocks, mirrored(block, 1))
	end
	table.freeze(blocks)
	return table.freeze({ Blocks = blocks, Accent = accent })
end

return BlockKit
