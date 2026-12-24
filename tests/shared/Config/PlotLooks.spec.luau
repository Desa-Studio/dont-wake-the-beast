--!strict
-- Tests for Config/PlotLooks: six looks, the first as the pen always was, that only use what the game has,
-- never look solid where a player walks and stay within what a phone draws (spec 007, P1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local World = require(ReplicatedStorage.Shared.Config.World)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local Block = require(ReplicatedStorage.Shared.Types.Block)
local PlotLook = require(ReplicatedStorage.Shared.Types.PlotLook)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The most loose parts a pen may add, and the most triangles it may have with the pen of the map under it:
-- eight of them are seen at once.
local MOST_PARTS, MOST_TRIANGLES = 70, 4000
local BLOCK_TRIANGLES = 12
-- What the pieces of the map have, as `py -m mapgen check <piece>` counts them.
local TRIANGLES: { [string]: number } = {
	Pen = 2066,
	PenTint = 164,
	Ammonite = 1026,
	IceCrystals = 396,
	IceSpires = 748,
}
table.freeze(TRIANGLES)
-- A character is this tall, in studs: lower, it would seem to walk through what is not solid; what lies lower
-- than a step is walked over.
local HEAD, STEP = 5, 0.4
-- How far out of a solid box its cover may stand.
local PROUD = 1
local HALF_GAP = World.PlotGap / 2

local function blocksOf(set: PlotLook.Set): { Block.Block }
	local all = table.clone(set.Blocks) :: { Block.Block }
	return table.move(set.Owned, 1, #set.Owned, #all + 1, all)
end

-- The corners of `block`, turned as it is, along the axes of the world.
local function boundsOf(block: Block.Block): (Vector3, Vector3)
	local frame = BlockParts.frameOf(block)
	local half = block.Size / 2
	local reach = (frame.XVector * half.X):Abs()
		+ (frame.YVector * half.Y):Abs()
		+ (frame.ZVector * half.Z):Abs()
	return frame.Position - reach, frame.Position + reach
end

-- Whether `block` stands on one of the solid boxes of the pen, or a little out of it, or behind the plot.
local function isCovered(block: Block.Block): boolean
	local low, high = boundsOf(block)
	if low.Z >= World.PlotDepth - 2 then
		return true
	end
	for _, solid in MapPieces.Pen.Solids do
		local from = solid.Center - solid.Size / 2 - Vector3.one * PROUD
		local to = solid.Center + solid.Size / 2 + Vector3.one * PROUD
		if low.X >= from.X and high.X <= to.X and low.Z >= from.Z and high.Z <= to.Z then
			return true
		end
	end
	return false
end

describe("PlotLooks", function()
	it("has six looks, from no rebirth to one a player can do", function()
		expect(#PlotLooks.Looks).toBe(6)
		expect(PlotLooks.Looks[1].From).toBe(0)
		for index = 2, #PlotLooks.Looks do
			expect(PlotLooks.Looks[index].From > PlotLooks.Looks[index - 1].From).toBe(true)
		end
		expect(PlotLooks.Looks[#PlotLooks.Looks].From <= #Rebirth.Steps).toBe(true)
	end)

	it("puts nothing over the pen of who was never reborn", function()
		local set = PlotLooks.Looks[1].Pen
		expect({ #set.Blocks, #set.Owned, #set.Pieces }).toEqual({ 0, 0, 0 })
	end)

	it("only uses pieces the map has, and gives every other look one to promise it with", function()
		for index, look in PlotLooks.Looks do
			for _, set in { look.Pen, look.Token } do
				for _, piece in set.Pieces do
					expect({ piece.Piece, MapPieces[piece.Piece] ~= nil }).toEqual({
						piece.Piece,
						true,
					})
				end
			end
			if index > 1 then
				expect(#look.Token.Pieces + #look.Token.Blocks > 0).toBe(true)
			end
		end
	end)

	it("adds few parts and few triangles", function()
		for index, look in PlotLooks.Looks do
			local blocks = #blocksOf(look.Pen)
			local triangles = TRIANGLES.Pen + TRIANGLES.PenTint + BLOCK_TRIANGLES * blocks
			for _, piece in look.Pen.Pieces do
				triangles += assert(TRIANGLES[piece.Piece], `count the triangles of {piece.Piece}`)
			end
			expect({ index, blocks + 2 * #look.Pen.Pieces <= MOST_PARTS }).toEqual({ index, true })
			expect({ index, triangles <= MOST_TRIANGLES }).toEqual({ index, true })
		end
	end)
end)

describe("PlotLooks and who walks by", function()
	it("puts nothing that looks solid where a player walks", function()
		local wrong = {}
		for index, look in PlotLooks.Looks do
			for _, block in blocksOf(look.Pen) do
				local low, high = boundsOf(block)
				if low.Y < HEAD and high.Y > STEP and not isCovered(block) then
					table.insert(wrong, `{index} {block.Name}`)
				end
			end
		end
		expect(wrong).toEqual({})
	end)

	it("keeps every block on its own side of the gap between two pens", function()
		local wrong = {}
		for index, look in PlotLooks.Looks do
			for _, block in blocksOf(look.Pen) do
				local low, high = boundsOf(block)
				if math.max(-low.X, high.X) > World.PlotWidth / 2 + HALF_GAP then
					table.insert(wrong, `{index} {block.Name}`)
				end
			end
		end
		expect(wrong).toEqual({})
	end)

	it("says which rebirth lights the next look in the 23 letters a phone has room for", function()
		local text = string.format(Copy.Plots.NextLook, #Rebirth.Steps)
		expect(utf8.len(text) :: number <= 23).toBe(true)
	end)
end)
