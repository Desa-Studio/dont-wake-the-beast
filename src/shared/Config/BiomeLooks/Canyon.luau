--!strict
-- The look of Canyon: sand and red rock, cacti, old bones and mesas in bands of colour round it.
local BlockKit = require(script.Parent.Parent.BlockKit)
local Decor = require(script.Parent.Parent.Parent.Types.Decor)

local block, turned, wedge = BlockKit.block, BlockKit.turned, BlockKit.wedge
local M = Enum.Material
local V = Vector3.new
local RGB = Color3.fromRGB

local CACTUS, CACTUS_LIGHT = RGB(84, 134, 76), RGB(110, 158, 88)
local BONE = RGB(236, 224, 194)
local DRY = RGB(196, 162, 88)
local RED, CREAM, RUST = RGB(196, 104, 66), RGB(226, 172, 120), RGB(168, 80, 54)

local CACTUS_TALL: Decor.Prefab = {
	Room = 1.6,
	Blocks = {
		block("Trunk", V(1.1, 5.6, 1.1), V(0, 2.7, 0), CACTUS),
		turned(block("Arm", V(0.75, 2.4, 0.75), V(1.05, 3.4, 0), CACTUS_LIGHT), 0, 0, -28),
		turned(block("ArmLow", V(0.7, 2, 0.7), V(-0.95, 2.6, 0), CACTUS_LIGHT), 0, 0, 32),
	},
}

local DRY_TUFT: Decor.Prefab = {
	Room = 1,
	Blocks = {
		turned(wedge("Blade", V(0.22, 1, 0.9), V(0.1, 0.45, 0), DRY), 0, 20, 12),
		turned(wedge("BladeTurned", V(0.22, 0.8, 0.8), V(-0.2, 0.35, 0.1), DRY), 0, 150, -12),
	},
}

local PEBBLES: Decor.Prefab = {
	Room = 1,
	Blocks = {
		turned(block("Pebble", V(0.9, 0.6, 0.8), V(0, 0.15, 0), RED), 10, 20, 8),
		turned(block("PebbleSmall", V(0.5, 0.4, 0.5), V(0.9, 0.1, 0.4), CREAM), 0, 50, 12),
	},
}

-- What is left of a beast much bigger than any that sleeps here now.
local RIBS: Decor.Prefab = (function()
	local blocks = { block("Spine", V(0.8, 0.5, 7), V(0, 0.1, 0), BONE) }
	for index, z in { -2.4, 0, 2.4 } do
		for _, side in { -1, 1 } do
			local rib =
				wedge(`Rib{index}`, V(0.5, 4.2 - index * 0.5, 0.7), V(side * 1.9, 1.7, z), BONE)
			table.insert(blocks, turned(rib, 0, 0, side * 18))
		end
	end
	return { Room = 4, Blocks = blocks }
end)()

local MESA: Decor.Prefab = {
	Room = 0,
	Blocks = {
		block("Base", V(58, 16, 60), V(0, 7, 0), RUST),
		turned(block("Band", V(50, 7, 52), V(0, 18, 0), CREAM), 0, 5, 0),
		turned(block("Top", V(44, 14, 46), V(1, 28, 0), RED), 0, -6, 0),
	},
}

local SPIRE: Decor.Prefab = {
	Room = 0,
	Blocks = {
		turned(block("Base", V(14, 14, 14), V(0, 5, 0), RED), 4, 20, 5),
		turned(block("Band", V(10, 6, 10), V(0.6, 14, 0), CREAM), 2, 45, 3),
		turned(block("Top", V(8, 12, 8), V(1, 22, 0.4), RUST), -4, 70, 6),
	},
}

local MESAS = { MESA }

-- A ledge of red rock in bands, as the mesas behind it.
local function ledge(height: number, width: number, color: Color3): Decor.Prefab
	return {
		Room = 0,
		Blocks = {
			block("EdgeLedge", V(width, height, 104), V(0, height / 2, 0), color),
			block("EdgeBand", V(width * 0.8, 0.6, 102), V(0, height + 0.25, 0), CREAM),
		},
	}
end

local Canyon: Decor.BiomeLook = {
	Ground = M.Sand,
	Patches = {
		{ Color = RGB(226, 176, 116), Material = M.Sand, Count = 4, Size = 46 },
		{ Color = RGB(196, 126, 80), Material = M.Sand, Count = 4, Size = 36 },
	},
	RoughColor = RGB(184, 112, 72),
	RoughMaterial = M.Sand,
	Field = {
		{
			Prefabs = { CACTUS_TALL },
			Count = 13,
			Clump = 1,
			Spread = 0,
			Scale = { 0.8, 1.25 },
			Turn = 180,
		},
		{
			Prefabs = { DRY_TUFT, PEBBLES, DRY_TUFT },
			Count = 9,
			Clump = 3,
			Spread = 6,
			Scale = { 0.8, 1.2 },
			Turn = 180,
		},
		{
			Prefabs = { RIBS },
			Count = 3,
			Clump = 1,
			Spread = 0,
			Scale = { 0.9, 1.1 },
			Turn = 180,
		},
	},
	Edge = { Prefabs = { ledge(1.9, 1.9, RED), ledge(2.6, 1.7, RUST) }, Length = 102 },
	Border = {
		{
			Scatter = {
				Prefabs = { SPIRE, CACTUS_TALL },
				Count = 7,
				Clump = 1,
				Spread = 0,
				Scale = { 0.8, 1.5 },
				Turn = 180,
			},
			From = 14,
			To = 34,
		},
		{
			Scatter = {
				Prefabs = MESAS,
				Count = 6,
				Clump = 1,
				Spread = 0,
				Scale = { 1, 1.5 },
				Turn = 12,
			},
			From = 80,
			To = 100,
		},
	},
	BorderEnd = {
		{
			Scatter = {
				Prefabs = MESAS,
				Count = 7,
				Clump = 1,
				Spread = 0,
				Scale = { 1.1, 1.7 },
				Turn = 12,
			},
			From = 60,
			To = 90,
		},
	},
	RockColors = { RGB(238, 146, 100), RGB(248, 166, 118), RGB(226, 132, 90) },
	RockMaterial = M.Sandstone,
}

return Canyon
