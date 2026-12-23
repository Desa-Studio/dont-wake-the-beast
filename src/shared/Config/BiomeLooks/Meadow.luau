--!strict
-- The look of Meadow: bright grass, clumps of flowers and a wood round it.
local BlockKit = require(script.Parent.Parent.BlockKit)
local Decor = require(script.Parent.Parent.Parent.Types.Decor)

local block, of = BlockKit.block, BlockKit.of
local turned, wedge = BlockKit.turned, BlockKit.wedge
local M = Enum.Material
local V = Vector3.new
local RGB = Color3.fromRGB

local GRASS, GRASS_LIGHT = RGB(86, 158, 58), RGB(140, 204, 78)
local LEAF, LEAF_DARK = RGB(112, 178, 66), RGB(74, 140, 60)
local BARK = RGB(140, 98, 66)

local TUFT: Decor.Prefab = {
	Room = 1.2,
	Blocks = {
		turned(wedge("Blade", V(0.3, 1.9, 1.1), V(0.15, 0.85, 0), GRASS), 0, 20, 10),
		turned(wedge("BladeTurned", V(0.3, 1.5, 1), V(-0.25, 0.65, 0.1), GRASS_LIGHT), 0, 140, -12),
	},
}

local function flower(color: Color3): Decor.Prefab
	return {
		Room = 0.7,
		Blocks = {
			turned(wedge("Stem", V(0.2, 1.1, 0.6), V(0, 0.5, 0), GRASS), 0, 30, 0),
			turned(block("Petals", V(0.85, 0.3, 0.85), V(0, 1.15, 0.2), color), 16, 45, 0),
		},
	}
end

-- A tree of the field: a thin trunk and a crown over everybody's head, of two blocks turned on their
-- corners so that it reads as a round of facets.
local TREE: Decor.Prefab = {
	Room = 2,
	Blocks = {
		of(turned(block("Trunk", V(1.2, 10, 1.2), V(0, 4.9, 0), BARK), 0, 20, 2), M.Wood),
		turned(block("Crown", V(6.4, 6, 6.4), V(0, 12.6, 0), LEAF_DARK), 40, 20, 38),
		turned(block("CrownTop", V(4.8, 4.8, 4.8), V(1.4, 15.2, 0.8), LEAF), 35, 65, 40),
	},
}

-- A fir of the wood round the strip, where nothing sleeps: its skirts reach low.
local FIR: Decor.Prefab = {
	Room = 3,
	Blocks = {
		of(block("Trunk", V(1.6, 7, 1.6), V(0, 3.2, 0), BARK), M.Wood),
		turned(block("Low", V(7, 7, 7), V(0, 7.6, 0), LEAF_DARK), 45, 10, 35),
		turned(block("Top", V(4.8, 4.8, 4.8), V(0, 12.4, 0), LEAF), 45, 40, 35),
	},
}

local function hill(color: Color3): Decor.Prefab
	return {
		Room = 0,
		Blocks = {
			of(turned(block("Hill", V(62, 62, 84), V(0, -16, 0), color), 0, 0, 45), M.Grass),
		},
	}
end

local TREES = { TREE, FIR, FIR }
local HILLS = { hill(RGB(158, 222, 112)), hill(RGB(134, 202, 104)) }

-- A clipped hedge: two heights in turns, so it does not read as one wall.
local function hedge(height: number, width: number, color: Color3): Decor.Prefab
	return {
		Room = 0,
		Blocks = {
			block("EdgeHedge", V(width, height, 104), V(0, height / 2, 0), color),
			block("EdgeTop", V(width * 0.7, 0.7, 102), V(0, height + 0.3, 0), LEAF),
		},
	}
end

local Meadow: Decor.BiomeLook = {
	Ground = M.Grass,
	Patches = {
		{ Color = RGB(214, 255, 128), Material = M.Grass, Count = 5, Size = 46 },
		{ Color = RGB(120, 190, 84), Material = M.Grass, Count = 4, Size = 40 },
	},
	RoughColor = RGB(198, 152, 104),
	RoughMaterial = M.Sand,
	Field = {
		{
			Prefabs = { TUFT },
			Count = 13,
			Clump = 4,
			Spread = 9,
			Scale = { 0.9, 1.35 },
			Turn = 180,
		},
		{
			Prefabs = {
				flower(RGB(255, 236, 110)),
				flower(RGB(250, 250, 245)),
				flower(RGB(246, 140, 170)),
			},
			Count = 15,
			Clump = 4,
			Spread = 5,
			Scale = { 0.9, 1.3 },
			Turn = 180,
		},
		{
			Prefabs = { TREE },
			Count = 7,
			Clump = 1,
			Spread = 0,
			Scale = { 1, 1.2 },
			Turn = 180,
		},
	},
	Edge = {
		Prefabs = { hedge(2.2, 1.9, LEAF_DARK), hedge(2.8, 1.7, RGB(86, 152, 64)) },
		Length = 102,
	},
	Border = {
		{
			Scatter = {
				Prefabs = TREES,
				Count = 11,
				Clump = 1,
				Spread = 0,
				Scale = { 1.1, 1.8 },
				Turn = 180,
			},
			From = 8,
			To = 40,
		},
		{
			Scatter = {
				Prefabs = HILLS,
				Count = 6,
				Clump = 1,
				Spread = 0,
				Scale = { 0.9, 1.3 },
				Turn = 14,
			},
			From = 84,
			To = 100,
		},
	},
	BorderEnd = {
		{
			Scatter = {
				Prefabs = TREES,
				Count = 8,
				Clump = 1,
				Spread = 0,
				Scale = { 1.1, 1.8 },
				Turn = 180,
			},
			From = 10,
			To = 36,
		},
		{
			Scatter = {
				Prefabs = HILLS,
				Count = 6,
				Clump = 1,
				Spread = 0,
				Scale = { 0.9, 1.3 },
				Turn = 14,
			},
			From = 84,
			To = 100,
		},
	},
	RockColors = { RGB(150, 152, 150) },
	RockMaterial = M.Rock,
}

return Meadow
