--!strict
-- The looks of the species of Volcano: embers, crust, basalt and obsidian, brighter or darker than
-- the warm ash they sleep on.
local BlockKit = require(script.Parent.Parent.BlockKit)

local block, glow, look = BlockKit.block, BlockKit.glow, BlockKit.look
local turned, wedge = BlockKit.turned, BlockKit.wedge
local V = Vector3.new
local RGB = Color3.fromRGB

local SOOT = RGB(58, 34, 38)

-- Ember Napper: a fox cub curled up, its big tail round it as far as its nose, the tip an ember.
local EMBER_ACCENT = RGB(206, 116, 10)
local FOX, FOX_DARK, FOX_CREAM = RGB(238, 122, 48), RGB(198, 84, 34), RGB(255, 230, 192)
local EMBER_NAPPER = look({
	turned(block("Torso", V(2.4, 1.7, 2.6), V(-0.1, -0.15, 0.5), FOX), 0, 20, 0),
	turned(block("Back", V(1.7, 0.6, 2), V(-0.1, 0.9, 0.5), FOX), 0, 20, 0),
	block("Head", V(2, 1.4, 1.5), V(0, 0.3, -1.5), FOX),
	wedge("Snout", V(0.9, 0.75, 0.9), V(0, 0, -2.65), FOX_CREAM),
	block("NoseTip", V(0.32, 0.26, 0.26), V(0, -0.05, -3.05), SOOT),
	turned(block("TailRoot", V(1.1, 1, 1.7), V(1, -0.4, 1.9), FOX_DARK), 0, 50, 0),
	turned(block("TailMiddle", V(1.3, 1.2, 2.2), V(2, -0.35, 0.3), FOX), 0, -4, 0),
	glow(turned(block("TailEnd", V(1.2, 1, 1.5), V(1.6, -0.45, -1.5), EMBER_ACCENT), 0, 32, 0)),
	glow(turned(wedge("TailTip", V(1.05, 0.9, 1.9), V(0.35, -0.5, -2.75), EMBER_ACCENT), 0, 62, 0)),
}, {
	turned(wedge("Ear", V(0.5, 1.6, 1.1), V(0.62, 1.6, -1.4), FOX), 0, 90, 0),
	turned(wedge("EarTip", V(0.55, 0.75, 0.52), V(0.92, 2.04, -1.4), SOOT), 0, 90, 0),
	block("Cheek", V(0.65, 0.6, 0.3), V(0.72, -0.05, -2.2), FOX_CREAM),
	turned(block("EyeShut", V(0.55, 0.15, 0.1), V(0.6, 0.5, -2.28), SOOT), 0, 0, -12),
}, EMBER_ACCENT)

-- Cinder Slumber: a stout tortoise under a high dome of lava whose crust, cooling, has broken into
-- plates.
local CINDER_ACCENT = RGB(208, 66, 8)
local CRUST, CRUST_LIGHT, SKIN = RGB(50, 44, 52), RGB(80, 70, 78), RGB(232, 170, 100)
local CINDER_SLUMBER = look({
	block("Torso", V(4.2, 1, 4.8), V(0, -0.2, 0.3), CRUST_LIGHT),
	glow(block("Lava", V(3.4, 2.1, 4), V(0, 1.2, 0.3), CINDER_ACCENT)),
	turned(block("PlateTop", V(2.4, 0.6, 2.7), V(0, 2.4, 0.3), CRUST), 0, 8, 0),
	turned(block("PlateFront", V(2.1, 1.9, 0.6), V(0, 1.35, -1.7), CRUST), 32, 0, 0),
	turned(block("PlateBack", V(2.1, 1.9, 0.6), V(0, 1.35, 2.3), CRUST), -32, 0, 0),
	block("Head", V(1.6, 1.4, 1.5), V(0, 0, -3.1), SKIN),
	wedge("Snout", V(1.4, 1, 0.8), V(0, -0.2, -4.2), SKIN),
	turned(wedge("Tail", V(0.7, 0.6, 1.2), V(0, -0.6, 3.2), SKIN), 0, 180, 0),
}, {
	turned(block("PlateSide", V(0.6, 1.9, 2.3), V(1.6, 1.35, 0.3), CRUST), 0, 0, 32),
	turned(block("PlateFore", V(1.3, 1.5, 0.6), V(1.35, 1.1, -1.4), CRUST_LIGHT), 28, -45, 0),
	turned(block("PlateHind", V(1.3, 1.5, 0.6), V(1.35, 1.1, 2), CRUST_LIGHT), -28, 45, 0),
	turned(block("EyeShut", V(0.5, 0.15, 0.1), V(0.45, 0.35, -3.88), SOOT), 0, 0, -10),
	turned(block("ForeLeg", V(1.3, 1, 1.4), V(1.9, -0.5, -2), SKIN), 0, -30, 0),
	turned(block("HindLeg", V(1.3, 1, 1.4), V(1.9, -0.5, 2.5), SKIN), 0, 30, 0),
}, CINDER_ACCENT)

-- Magma Mumbler: a rhino of basalt, its back a cliff of columns with magma between them, its great
-- horn red hot.
local MAGMA_ACCENT = RGB(214, 56, 8)
local BASALT, BASALT_DARK, BASALT_TOP = RGB(70, 72, 100), RGB(44, 45, 68), RGB(164, 160, 182)
local MAGMA_MUMBLER = look({
	block("Torso", V(3.8, 2.4, 5.4), V(0, 0.2, 0.8), BASALT),
	block("Shoulders", V(4.4, 2.6, 2.2), V(0, 0.3, -1.4), BASALT_DARK),
	glow(block("Magma", V(2.8, 0.8, 4.2), V(0, 1.7, 0.5), MAGMA_ACCENT)),
	block("ColumnFront", V(1.5, 2, 1.3), V(-0.7, 2.2, -1.5), BASALT),
	block("ColumnHigh", V(1.4, 2.8, 1.5), V(0.85, 2.4, -0.8), BASALT_DARK),
	block("ColumnMiddle", V(1.5, 2.3, 1.5), V(-0.7, 2.2, 0.2), BASALT_DARK),
	block("ColumnLow", V(1.4, 1.6, 1.4), V(0.85, 1.9, 0.9), BASALT),
	block("ColumnBack", V(1.6, 1.4, 1.4), V(-0.5, 1.7, 1.9), BASALT),
	block("Head", V(2.3, 1.8, 2.4), V(0, -0.1, -3.6), BASALT),
	block("Snout", V(1.9, 1.3, 1.2), V(0, -0.3, -5.3), BASALT_TOP),
	glow(turned(block("Horn", V(0.75, 1.3, 1), V(0, 0.7, -5.5), MAGMA_ACCENT), -24, 0, 0)),
	glow(turned(wedge("HornTip", V(0.65, 1.9, 0.9), V(0, 2.1, -5.7), MAGMA_ACCENT), 14, 0, 0)),
	wedge("HornSmall", V(0.5, 0.9, 0.7), V(0, 1.2, -4.1), BASALT_TOP),
	turned(wedge("Tail", V(0.6, 0.7, 1.3), V(0, 0, 4.1), BASALT_DARK), 0, 180, 0),
}, {
	turned(wedge("Ear", V(0.4, 0.9, 0.7), V(0.95, 1.2, -2.9), BASALT_TOP), 0, 90, 0),
	turned(block("EyeShut", V(0.1, 0.16, 0.6), V(1.19, 0.2, -4), BASALT_TOP), -12, 0, 0),
	glow(turned(block("CrackHigh", V(0.2, 0.3, 1.5), V(1.88, 0.8, 0.8), MAGMA_ACCENT), 34, 0, 0)),
	glow(turned(block("CrackLow", V(0.2, 0.3, 1.4), V(1.88, 0.75, 1.9), MAGMA_ACCENT), -34, 0, 0)),
	turned(block("ForeLeg", V(1.3, 1, 2.2), V(2, -0.5, -2.7), BASALT), 0, 12, 0),
	turned(block("HindLeg", V(1.3, 1.5, 2.2), V(2, -0.25, 2.7), BASALT_DARK), 0, -12, 0),
}, MAGMA_ACCENT)

-- Obsidian Dreamer: a panther of purple glass, long and low, blades of it down its back and a tail
-- that ends in one.
local OBSIDIAN_ACCENT = RGB(184, 24, 132)
local GLASS, GLASS_DARK, BLADE = RGB(78, 48, 128), RGB(46, 28, 80), RGB(168, 128, 232)
local OBSIDIAN_DREAMER = look({
	block("Torso", V(2.6, 1.8, 5.8), V(0, -0.05, 0.8), GLASS),
	block("Shoulders", V(3, 2.2, 2), V(0, 0.2, -1.3), GLASS),
	block("Head", V(2.2, 1.7, 1.8), V(0, 0.5, -3.4), GLASS),
	block("Snout", V(1.3, 0.8, 0.7), V(0, 0.1, -4.6), GLASS_DARK),
	glow(block("NoseTip", V(0.5, 0.3, 0.2), V(0, 0.4, -4.95), OBSIDIAN_ACCENT)),
	turned(wedge("BladeFront", V(0.4, 2.2, 1.4), V(0, 2.2, -1.2), BLADE), 14, 0, 0),
	glow(turned(wedge("BladeMiddle", V(0.4, 2.4, 1.4), V(0, 1.9, 0.3), OBSIDIAN_ACCENT), 14, 0, 0)),
	turned(wedge("BladeBack", V(0.4, 1.9, 1.3), V(0, 1.6, 1.8), BLADE), 14, 0, 0),
	turned(block("TailRoot", V(0.8, 0.8, 2.4), V(0.5, -0.4, 4.6), GLASS_DARK), 0, 28, 0),
	turned(block("TailRise", V(0.7, 0.7, 2.6), V(1.2, 0.8, 6), GLASS_DARK), -66, 10, 0),
	glow(turned(wedge("TailBlade", V(0.4, 2, 1.3), V(1.3, 2.8, 6.2), OBSIDIAN_ACCENT), -14, 10, 0)),
}, {
	turned(wedge("Ear", V(0.5, 1, 0.8), V(0.7, 1.8, -3.2), GLASS_DARK), 0, 90, 0),
	turned(wedge("Cheek", V(0.35, 1, 1.5), V(1.3, 0.5, -2.8), BLADE), 0, 24, -20),
	glow(
		turned(block("EyeShut", V(0.7, 0.16, 0.1), V(0.62, 0.6, -4.33), OBSIDIAN_ACCENT), 0, 0, -12)
	),
	turned(wedge("BladeShoulder", V(0.4, 2.2, 1.5), V(1.4, 1.6, -0.9), BLADE), 14, 10, -28),
	turned(wedge("BladeHip", V(0.4, 1.6, 1.3), V(1.4, 1.2, 2.6), BLADE), 14, 10, -28),
	block("Paw", V(0.95, 0.8, 3), V(0.8, -0.6, -4.2), GLASS),
	turned(block("Haunch", V(1.3, 2, 2.5), V(1.6, 0, 2.7), GLASS), 0, -10, 0),
}, OBSIDIAN_ACCENT)

return table.freeze({
	volcano_common = EMBER_NAPPER,
	volcano_uncommon = CINDER_SLUMBER,
	volcano_rare = MAGMA_MUMBLER,
	volcano_epic = OBSIDIAN_DREAMER,
})
