--!strict
-- Tests for Config/PlotLooks: six looks, the first as the pen always was, that only use what the game has,
-- cover the same ground and stay within what a phone draws (spec 007, P1). That nothing of them stands where a
-- player walks is of mapgen/tests/test_pieces.py, which has their cubes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local World = require(ReplicatedStorage.Shared.Config.World)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The most pieces a pen may have: eight of them are seen at once. How many triangles is of mapgen too.
local MOST_PIECES = 5
local HALF_GAP = World.PlotGap / 2
-- The tips of the golden wings, behind the plot, reach this far into that of the neighbour.
local BEHIND = 1

describe("PlotLooks", function()
	it("has six looks, from no rebirth to one a player can do", function()
		expect(#PlotLooks.Looks).toBe(6)
		expect(PlotLooks.Looks[1].From).toBe(0)
		for index = 2, #PlotLooks.Looks do
			expect(PlotLooks.Looks[index].From > PlotLooks.Looks[index - 1].From).toBe(true)
		end
		expect(PlotLooks.Looks[#PlotLooks.Looks].From <= #Rebirth.Steps).toBe(true)
	end)

	it("leaves the pen of who was never reborn as it always was", function()
		local set = PlotLooks.Looks[1].Pen
		expect({ #set.Blocks, #set.Pieces, set.Pieces[1].Piece }).toEqual({ 0, 1, "Pen" })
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
			expect({ index, #look.Pen.Pieces <= MOST_PIECES }).toEqual({ index, true })
			if index > 1 then
				expect(#look.Token.Pieces + #look.Token.Blocks > 0).toBe(true)
			end
		end
	end)

	it("gives the colour of the plot only to what the game colours", function()
		for _, look in PlotLooks.Looks do
			for _, piece in look.Pen.Pieces do
				expect({ piece.Piece, piece.Owned == true }).toEqual({
					piece.Piece,
					MapPieces[piece.Piece].Tinted,
				})
			end
		end
	end)
end)

describe("PlotLooks and the plot", function()
	it("covers the whole plot and stays on its own side of the gap between two pens", function()
		for index, look in PlotLooks.Looks do
			local front, back, side = math.huge, -math.huge, 0
			for _, piece in look.Pen.Pieces do
				local made = MapPieces[piece.Piece]
				front = math.min(front, made.Offset.Z - made.Size.Z / 2)
				back = math.max(back, made.Offset.Z + made.Size.Z / 2)
				local isBehind = made.Offset.Z > World.PlotDepth
				local wide = math.abs(made.Offset.X) + made.Size.X / 2
				side = math.max(side, if isBehind then wide - BEHIND else wide)
			end
			expect({ index, front <= 0, back >= World.PlotDepth }).toEqual({ index, true, true })
			expect({ index, side <= World.PlotWidth / 2 + HALF_GAP }).toEqual({ index, true })
		end
	end)

	it("says which rebirth lights the next look in the 23 letters a phone has room for", function()
		local text = string.format(Copy.Plots.NextLook, #Rebirth.Steps)
		expect(utf8.len(text) :: number <= 23).toBe(true)
	end)
end)
