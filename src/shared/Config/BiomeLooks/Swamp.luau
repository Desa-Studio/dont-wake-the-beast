--!strict
-- The look of Swamp: dark wet ground, still water, reeds, dead trees and mushrooms that glow.
local BlockKit = require(script.Parent.Parent.BlockKit)
local Decor = require(script.Parent.Parent.Parent.Types.Decor)

local block, disc, glow, of = BlockKit.block, BlockKit.disc, BlockKit.glow, BlockKit.of
local round, turned, wedge = BlockKit.round, BlockKit.turned, BlockKit.wedge
local M = Enum.Material
local V = Vector3.new
local RGB = Color3.fromRGB

local REED, REED_HEAD = RGB(150, 166, 80), RGB(128, 82, 50)
local DEAD, DEAD_LIGHT = RGB(134, 116, 102), RGB(164, 146, 126)
local MOSS = RGB(112, 142, 78)
local STEM = RGB(206, 200, 176)
-- Neon burns to about twice its colour: these are teal and violet once lit.
local TEAL, VIOLET = RGB(20, 120, 104), RGB(98, 44, 150)

local REEDS: Decor.Prefab = {
	Room = 1,
	Blocks = {
		turned(block("Reed", V(0.22, 3.6, 0.22), V(0, 1.7, 0), REED), 4, 0, 6),
		turned(wedge("ReedLeaf", V(0.2, 2.6, 0.6), V(0.5, 1.2, 0.2), REED), 0, 70, -8),
		turned(block("ReedHead", V(0.45, 1, 0.45), V(-0.2, 3.5, 0.15), REED_HEAD), 4, 0, 6),
	},
}

local function mushroom(color: Color3): Decor.Prefab
	return {
		Room = 1,
		Blocks = {
			round("Stem", V(0.45, 1, 0.45), V(0, 0.45, 0), STEM),
			glow(turned(round("Cap", V(1.25, 0.35, 1.25), V(0, 1, 0), color), 6, 25, 84)),
		},
	}
end

-- A mushroom as tall as a tree, for the banks.
local function giant(color: Color3): Decor.Prefab
	return {
		Room = 3,
		Blocks = {
			turned(round("Stem", V(1.8, 11, 1.8), V(0, 5, 0), STEM), 4, 0, 95),
			glow(turned(round("Cap", V(9, 1.2, 9), V(-0.5, 10.8, 0.4), color), 5, 25, 97)),
			turned(round("CapTop", V(6, 1.4, 6), V(-0.6, 12, 0.5), DEAD), 5, 25, 97),
		},
	}
end

local DEAD_TREE: Decor.Prefab = {
	Room = 1.5,
	Blocks = {
		of(turned(block("Trunk", V(1.1, 10, 1.1), V(0, 4.8, 0), DEAD), 3, 0, 5), M.Wood),
		of(
			turned(block("Branch", V(0.6, 4.4, 0.6), V(1.2, 8.6, 0), DEAD_LIGHT), 0, 0, -48),
			M.Wood
		),
		of(
			turned(block("BranchLow", V(0.5, 3.4, 0.5), V(-1.6, 7.4, 0.4), DEAD_LIGHT), 14, 0, 52),
			M.Wood
		),
	},
}

local WILLOW: Decor.Prefab = {
	Room = 3,
	Blocks = {
		of(turned(block("Trunk", V(2, 9, 2), V(0, 4.3, 0), DEAD), -4, 0, 4), M.Wood),
		turned(block("Crown", V(8, 6, 8), V(0, 10.4, 0), RGB(84, 112, 58)), 28, 30, 24),
		turned(block("Veil", V(6, 6, 6), V(2.4, 8.4, 1.2), RGB(108, 134, 64)), 20, 70, 30),
	},
}

local LILY: Decor.Prefab = {
	Room = 1.2,
	Blocks = {
		disc("Pad", 2, 0.26, RGB(104, 150, 74)),
		turned(block("Bud", V(0.5, 0.4, 0.5), V(0.3, 0.4, 0.2), RGB(232, 170, 200)), 0, 45, 20),
	},
}

local function bank(color: Color3): Decor.Prefab
	return {
		Room = 0,
		Blocks = {
			of(turned(block("Bank", V(56, 56, 80), V(0, -20, 0), color), 0, 0, 45), M.Grass),
		},
	}
end

local TREES = { WILLOW, DEAD_TREE, giant(TEAL), WILLOW, giant(VIOLET) }
local BANKS = { bank(RGB(112, 142, 92)), bank(RGB(130, 156, 98)) }

-- A bank of fallen trunks, one on another.
local function logs(height: number, width: number, color: Color3): Decor.Prefab
	return {
		Room = 0,
		Blocks = {
			of(block("EdgeLog", V(width, height, 104), V(0, height / 2, 0), color), M.Wood),
			of(block("EdgeMoss", V(width * 0.8, 0.5, 100), V(0, height + 0.2, 0), MOSS), M.Grass),
		},
	}
end

local Swamp: Decor.BiomeLook = {
	Ground = M.Grass,
	Patches = {
		{ Color = RGB(136, 112, 78), Material = M.Sand, Count = 5, Size = 44 },
		{ Color = RGB(72, 124, 120), Material = M.Glass, Count = 5, Size = 26, Floats = LILY },
	},
	RoughColor = RGB(132, 104, 74),
	RoughMaterial = M.Sand,
	Field = {
		{
			Prefabs = { REEDS },
			Count = 15,
			Clump = 2,
			Spread = 4,
			Scale = { 0.9, 1.3 },
			Turn = 180,
		},
		{
			Prefabs = { mushroom(TEAL), mushroom(VIOLET) },
			Count = 10,
			Clump = 3,
			Spread = 3,
			Scale = { 0.8, 1.2 },
			Turn = 180,
		},
		{
			Prefabs = { DEAD_TREE },
			Count = 6,
			Clump = 1,
			Spread = 0,
			Scale = { 1, 1.25 },
			Turn = 180,
		},
	},
	Edge = { Prefabs = { logs(1.8, 1.9, DEAD), logs(2.4, 1.7, DEAD_LIGHT) }, Length = 102 },
	Border = {
		{
			Scatter = {
				Prefabs = TREES,
				Count = 11,
				Clump = 1,
				Spread = 0,
				Scale = { 1, 1.7 },
				Turn = 180,
			},
			From = 8,
			To = 40,
		},
		{
			Scatter = {
				Prefabs = BANKS,
				Count = 6,
				Clump = 1,
				Spread = 0,
				Scale = { 0.9, 1.2 },
				Turn = 14,
			},
			From = 80,
			To = 98,
		},
	},
	BorderEnd = {},
	RockColors = { RGB(96, 104, 92) },
	RockMaterial = M.Rock,
}

return Swamp
