--!strict
-- Kit: what the looks of a pen are written with (spec 007, P1): the four pieces a pen is cut in, as
-- mapgen/pieces/plots.py makes them, and the blocks of what promises a look.
local BlockTypes = require(script.Parent.Parent.Parent.Types.Block)
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)

type Block = BlockTypes.Block
type Set = PlotLook.Set

-- The pieces of a pen, from its gate to what stands behind it.
local PARTS = table.freeze({ "Gate", "Front", "Back", "Slope" })
-- As the pen of the map always stood: over the ground of the plot, or both would flicker.
local AT = Vector3.new(0, 0.02, 0)

local Kit = {}

-- Joins lists of blocks into one, frozen.
function Kit.join(lists: { { Block } }): { Block }
	local all: { Block } = {}
	for _, list in lists do
		table.move(list, 1, #list, #all + 1, all)
	end
	return table.freeze(all)
end

-- A set of `blocks`, as `join` gives them, and of `pieces`.
function Kit.set(blocks: { Block }, pieces: { PlotLook.Piece }): Set
	return table.freeze({ Blocks = blocks, Pieces = table.freeze(pieces) })
end

-- `blocks`, written for the right side, on both sides.
function Kit.both(blocks: { Block }): { Block }
	return BlockKit.look({}, blocks, Color3.new()).Blocks
end

-- `blocks` at `scale` of their size.
function Kit.scaled(blocks: { Block }, scale: number): { Block }
	local small: { Block } = {}
	for _, block in blocks do
		table.insert(
			small,
			table.freeze({
				Name = block.Name,
				Size = block.Size * scale,
				Offset = block.Offset * scale,
				Color = block.Color,
				Material = block.Material,
				Shape = block.Shape,
				Tilt = block.Tilt,
			})
		)
	end
	return table.freeze(small)
end

-- The piece `name` of the map at `at`, `scale` times as big and turned `turn` degrees.
function Kit.piece(name: string, at: Vector3, scale: number, turn: number): PlotLook.Piece
	return table.freeze({ Piece = name, At = at, Turn = turn, Scale = scale })
end

-- A pen that is the piece `name` alone, as the first look.
function Kit.whole(name: string): Set
	return Kit.set({}, { Kit.piece(name, AT, 1, 0) })
end

-- The pen `name`, of its four pieces, and `owned`, a piece in the colour of the plot.
function Kit.pen(name: string, owned: string?): Set
	local pieces: { PlotLook.Piece } = {}
	for _, part in PARTS do
		table.insert(pieces, Kit.piece(name .. part, AT, 1, 0))
	end
	if owned then
		table.insert(
			pieces,
			table.freeze({ Piece = owned, At = AT, Turn = 0, Scale = 1, Owned = true })
		)
	end
	return Kit.set({}, pieces)
end

return Kit
