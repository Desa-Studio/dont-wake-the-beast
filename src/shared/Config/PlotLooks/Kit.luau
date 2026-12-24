--!strict
-- Kit: what the looks of a pen are written with (spec 007, P1): the blocks that cover the fence of the
-- piece `Pen`, its posts, the edge of its floor and its lamps. The places come from mapgen/pieces/pen.py.
local BlockTypes = require(script.Parent.Parent.Parent.Types.Block)
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)

type Block = BlockTypes.Block
type Set = PlotLook.Set

-- The middle of the fence at both sides and at the back, and how long each of them is.
local SIDE_X, SIDE_Z, SIDE_LONG = 19.5, 25.5, 47.2
local BACK_Z, BACK_LONG = 48.5, 40.2
-- Its posts: how far back those of a side are, and how far to the right those of the back are.
local SIDE_POSTS = table.freeze({ 7.5, 13.5, 19.5, 25.5, 31.5, 37.5, 43.5 })
local BACK_POSTS = table.freeze({ -13.5, -7.5, -1.5, 4.5, 10.5 })
-- The top of the board of the gate.
local GATE = Vector3.new(0, 15, 0.5)
-- Where a lamp hangs beside the board of the gate: under it, it would fill the view of who comes in, whose
-- camera goes below the board.
local LAMP = Vector3.new(10.2, 14.4, 0.5)

local Kit = {}

-- What a rail is: how high its middle is, how thick and how tall, its colour and whether it glows.
export type Rail = {
	read Up: number,
	read Thick: number,
	read Tall: number,
	read Color: Color3,
	read Glows: boolean?,
}

-- Which posts: all of them, or one out of two, the first or the second.
export type Which = "all" | "odd" | "even"

-- Joins lists of blocks into one, frozen.
function Kit.join(lists: { { Block } }): { Block }
	local all: { Block } = {}
	for _, list in lists do
		table.move(list, 1, #list, #all + 1, all)
	end
	return table.freeze(all)
end

-- A set of `blocks` and `owned`, as `join` gives them, and of `pieces`.
function Kit.set(blocks: { Block }, owned: { Block }, pieces: { PlotLook.Piece }): Set
	return table.freeze({ Blocks = blocks, Owned = owned, Pieces = table.freeze(pieces) })
end

-- `blocks`, written for the right side, on both sides.
function Kit.both(blocks: { Block }): { Block }
	return BlockKit.look({}, blocks, Color3.new()).Blocks
end

-- `block`, `by` farther.
function Kit.moved(block: Block, by: Vector3): Block
	return table.freeze({
		Name = block.Name,
		Size = block.Size,
		Offset = block.Offset + by,
		Color = block.Color,
		Material = block.Material,
		Shape = block.Shape,
		Tilt = block.Tilt,
	})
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

-- `blocks`, all of them `by` farther.
function Kit.shifted(blocks: { Block }, by: Vector3): { Block }
	local moved: { Block } = {}
	for _, block in blocks do
		table.insert(moved, Kit.moved(block, by))
	end
	return table.freeze(moved)
end

-- `blocks`, written from the middle of their foot, on top of the board of the gate.
function Kit.onGate(blocks: { Block }): { Block }
	return Kit.shifted(blocks, GATE)
end

-- `rail` round the pen: at both sides and at the back.
function Kit.rail(rail: Rail): { Block }
	local side = BlockKit.block(
		"Rail",
		Vector3.new(rail.Thick, rail.Tall, SIDE_LONG),
		Vector3.new(SIDE_X, rail.Up, SIDE_Z),
		rail.Color
	)
	local back = BlockKit.block(
		"BackRail",
		Vector3.new(BACK_LONG, rail.Tall, rail.Thick),
		Vector3.new(0, rail.Up, BACK_Z),
		rail.Color
	)
	if rail.Glows then
		return BlockKit.look({ BlockKit.glow(back) }, { BlockKit.glow(side) }, rail.Color).Blocks
	end
	return BlockKit.look({ back }, { side }, rail.Color).Blocks
end

local function isAmong(which: Which, index: number): boolean
	return which == "all" or (index % 2 == 1) == (which == "odd")
end

-- What `make` gives, the blocks of a post whose middle is on the origin, on each of the posts `which` of
-- both sides: it is written for the right one.
function Kit.sidePosts(which: Which, make: () -> { Block }): { Block }
	local sides: { Block } = {}
	local blocks = make()
	for index, z in SIDE_POSTS do
		if isAmong(which, index) then
			for _, block in blocks do
				table.insert(sides, Kit.moved(block, Vector3.new(SIDE_X, 0, z)))
			end
		end
	end
	return Kit.both(sides)
end

-- The same, on the posts of the back too.
function Kit.posts(which: Which, make: () -> { Block }): { Block }
	local all = { Kit.sidePosts(which, make) }
	local blocks = make()
	for index, x in BACK_POSTS do
		if isAmong(which, index) then
			table.insert(all, Kit.shifted(blocks, Vector3.new(x, 0, BACK_Z)))
		end
	end
	return Kit.join(all)
end

-- The edge of the floor: a step across the mouth and one along each side, in `color`.
function Kit.edge(color: Color3): { Block }
	return BlockKit.look({
		BlockKit.block("Step", Vector3.new(34, 0.3, 1.4), Vector3.new(0, 0.12, 1.2), color),
	}, {
		BlockKit.block("Curb", Vector3.new(0.9, 0.3, 46), Vector3.new(18.5, 0.12, 25.5), color),
	}, color).Blocks
end

-- A lamp at each end of the board of the gate: its cap in `iron` and its light in `light`.
function Kit.lamps(iron: Color3, light: Color3): { Block }
	return Kit.both({
		BlockKit.block("LampCap", Vector3.new(2, 0.6, 2), LAMP, iron),
		BlockKit.glow(
			BlockKit.block("Lamp", Vector3.new(1.5, 1.6, 1.5), LAMP - Vector3.new(0, 1.1, 0), light)
		),
	})
end

-- A piece of the map at `at`, `scale` times as big and turned `turn` degrees.
function Kit.piece(
	name: string,
	at: Vector3,
	scale: number,
	turn: number,
	paint: { read Tint: Color3?, read Glow: Color3? }?
): PlotLook.Piece
	return table.freeze({
		Piece = name,
		At = at,
		Turn = turn,
		Scale = scale,
		Tint = if paint then paint.Tint else nil,
		Glow = if paint then paint.Glow else nil,
	})
end

return Kit
