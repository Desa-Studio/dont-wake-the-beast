--!strict
-- The looks of the species of Canyon: armour, rock and bone.
local BlockKit = require(script.Parent.Parent.BlockKit)

local block, glow, look = BlockKit.block, BlockKit.glow, BlockKit.look
local turned, wedge = BlockKit.turned, BlockKit.wedge
local V = Vector3.new
local RGB = Color3.fromRGB

local BONE = RGB(228, 214, 180)

-- Pebble Puff: an armadillo rolled up in a ball of stone plates, embers in the joints between them.
local PEBBLE_ACCENT = RGB(190, 84, 10)
local PLATE, PLATE_DARK, SOFT = RGB(196, 176, 148), RGB(158, 138, 116), RGB(206, 168, 128)
local PEBBLE_PUFF = look({
	block("Torso", V(0.8, 2.4, 2.4), V(0, 0.3, 0), PLATE),
	turned(block("PlateMiddle", V(0.9, 2.2, 2.2), V(0, 0.45, 0), PLATE), 45, 0, 0),
	glow(turned(block("JointRight", V(0.35, 2.1, 2.1), V(0.6, 0.3, 0), PEBBLE_ACCENT), 22, 0, 0)),
	glow(turned(block("JointLeft", V(0.35, 2.1, 2.1), V(-0.6, 0.3, 0), PEBBLE_ACCENT), 22, 0, 0)),
	turned(wedge("Snout", V(0.8, 0.7, 1.1), V(0.1, -0.6, -1.7), SOFT), 0, 8, 0),
	turned(wedge("Tail", V(0.6, 0.6, 1.8), V(-0.5, -0.65, -1.7), PLATE_DARK), 0, 195, 0),
}, {
	block("Plate", V(0.7, 2.1, 2.1), V(1.1, 0.25, 0), PLATE_DARK),
	turned(block("PlateTurned", V(0.6, 1.9, 1.9), V(1.1, 0.35, 0), PLATE_DARK), 45, 0, 0),
	turned(block("PlateEnd", V(0.5, 1.4, 1.4), V(1.6, 0.15, 0), PLATE), 20, 0, 0),
	turned(wedge("Ear", V(0.25, 0.8, 0.5), V(0.45, -0.1, -1.45), SOFT), 20, 0, -20),
}, PEBBLE_ACCENT)

-- Dusty Drowse: a desert lizard flat on the sand, stone spikes with pale tips down its back, a
-- collar of bone behind its head and a thick tail round to one side.
local DUSTY_ACCENT = RGB(170, 128, 24)
local SAND, SAND_DARK, SPIKE = RGB(206, 160, 100), RGB(166, 120, 74), RGB(134, 112, 92)
local DUSTY_DROWSE = look({
	block("Torso", V(2.6, 1.4, 4), V(0, -0.3, 0), SAND),
	turned(block("Back", V(1.6, 1.6, 3.6), V(0, 0.15, 0), SAND_DARK), 0, 0, 45),
	block("Head", V(1.7, 1, 1.4), V(0, -0.45, -3), SAND),
	wedge("Snout", V(1.4, 0.8, 1.3), V(0, -0.55, -4.3), SAND),
	turned(block("CollarTop", V(1.2, 1.7, 0.35), V(0, 0.9, -2.2), BONE), 24, 0, 0),
	turned(block("TailRoot", V(1.4, 1, 2.2), V(-0.3, -0.5, 2.8), SAND), 0, -20, 0),
	turned(block("TailMiddle", V(1, 0.8, 2), V(-1.4, -0.6, 4.2), SAND), 0, -58, 0),
	turned(wedge("TailTip", V(0.7, 0.6, 2), V(-3, -0.7, 4.2), SAND_DARK), 0, 70, 0),
	wedge("SpikeFront", V(0.5, 1.1, 0.9), V(0, 1.6, -0.9), SPIKE),
	wedge("SpikeMiddle", V(0.5, 1.4, 1), V(0, 1.7, 0.3), SPIKE),
	wedge("SpikeBack", V(0.5, 1.1, 0.9), V(0, 1.5, 1.5), SPIKE),
	glow(wedge("TipFront", V(0.55, 0.6, 0.5), V(0, 2, -0.7), DUSTY_ACCENT)),
	glow(wedge("TipMiddle", V(0.55, 0.7, 0.5), V(0, 2.2, 0.55), DUSTY_ACCENT)),
	glow(wedge("TipBack", V(0.55, 0.6, 0.5), V(0, 1.9, 1.7), DUSTY_ACCENT)),
}, {
	turned(wedge("Collar", V(0.35, 1.3, 1.5), V(1.1, 0.3, -2.1), BONE), 0, -60, -50),
	turned(block("ForeLeg", V(1.6, 0.5, 0.7), V(1.7, -0.75, -1.5), SAND_DARK), 0, 35, 0),
	turned(block("HindLeg", V(1.7, 0.6, 0.8), V(1.7, -0.7, 1.5), SAND_DARK), 0, -30, 0),
}, DUSTY_ACCENT)

-- Cliffsnorer: a rust-red ram as broad as a boulder, with glowing horns that curl forward; the wild
-- beasts of Canyon are of this species, so its body stays on the middle of the server's.
local CLIFF_ACCENT = RGB(190, 80, 10)
local RUST, RUST_DARK = RGB(168, 68, 48), RGB(108, 42, 34)
local CLIFFSNORER = look({
	block("Torso", V(3.6, 2, 4.8), V(0, 0, 0), RUST),
	turned(wedge("HumpBack", V(3.2, 1.6, 3), V(0, 1.75, 0.9), RUST), 0, 180, 0),
	wedge("HumpFront", V(3.2, 1.6, 1.6), V(0, 1.75, -1.4), RUST_DARK),
	turned(block("Mane", V(3, 2.2, 1), V(0, 0.3, -2.5), RUST_DARK), -14, 0, 0),
	block("Head", V(2.2, 1.7, 1.8), V(0, 0, -3.5), RUST),
	wedge("Snout", V(1.6, 1.2, 1.1), V(0, -0.25, -4.9), BONE),
	block("Mask", V(1.7, 0.4, 1.7), V(0, 1, -3.5), BONE),
	turned(wedge("Tail", V(0.6, 0.7, 1.3), V(0, 0, 3), RUST_DARK), 0, 180, 0),
}, {
	turned(block("HornRoot", V(1.2, 0.7, 0.8), V(1.6, 1.1, -3.3), RUST_DARK), 0, 0, 14),
	glow(turned(block("Horn", V(0.7, 0.7, 1.5), V(2.2, 0.9, -3.9), CLIFF_ACCENT), -28, -8, 0)),
	glow(turned(wedge("HornTip", V(0.7, 0.7, 1.4), V(2.1, 0.75, -5.1), CLIFF_ACCENT), 24, 14, 0)),
	turned(block("Plate", V(0.5, 1.5, 2.2), V(1.8, 0.7, -0.6), RUST_DARK), 0, 0, 16),
}, CLIFF_ACCENT)

-- Boulderdream: a landslide asleep: slabs of rock on its back with copper veins between them, two
-- horns in a row and a club on its tail.
local BOULDER_ACCENT = RGB(190, 40, 16)
local ROCK, ROCK_LIGHT, HIDE = RGB(142, 126, 114), RGB(180, 160, 138), RGB(110, 92, 84)
local BOULDERDREAM = look({
	block("Torso", V(4.4, 2, 6.4), V(0, 0, 0), HIDE),
	turned(block("SlabFront", V(4.6, 1.7, 2.3), V(0.1, 1.5, -2), ROCK_LIGHT), 16, 6, 4),
	turned(block("SlabMiddle", V(4.8, 2, 2.4), V(-0.1, 2.1, 0.1), ROCK), 4, -8, -5),
	turned(block("SlabBack", V(4.2, 1.6, 2.2), V(0.1, 1.4, 2.2), ROCK_LIGHT), -18, 7, 3),
	turned(wedge("Peak", V(2.2, 1.6, 2.2), V(-0.3, 3.5, 0.2), ROCK_LIGHT), 0, 30, 0),
	glow(turned(block("VeinFront", V(4.3, 2, 0.5), V(0, 1.5, -0.95), BOULDER_ACCENT), 8, 0, 0)),
	glow(turned(block("VeinBack", V(4.1, 1.9, 0.5), V(0, 1.4, 1.25), BOULDER_ACCENT), -8, 0, 0)),
	block("Head", V(2.6, 1.9, 2.2), V(0, -0.05, -4.1), HIDE),
	wedge("Snout", V(2.1, 1.5, 1.5), V(0, -0.25, -5.9), HIDE),
	turned(block("Brow", V(2.8, 0.6, 1.7), V(0, 1.1, -4), ROCK), 10, 0, 0),
	turned(wedge("HornBig", V(0.7, 2, 1), V(0, 1.1, -5.9), BONE), 12, 180, 0),
	turned(wedge("HornSmall", V(0.6, 1.2, 0.8), V(0, 1.8, -4.4), BONE), 12, 180, 0),
	block("Tail", V(1.2, 1, 2.2), V(0.2, -0.5, 4), HIDE),
	turned(block("Club", V(1.8, 1.6, 1.6), V(0.4, -0.2, 5.6), ROCK), 0, 40, 12),
}, {
	turned(block("ForeLeg", V(1.3, 1, 2.2), V(2.3, -0.5, -2.8), HIDE), 0, 14, 0),
	turned(block("HindLeg", V(1.4, 1.5, 2.2), V(2.2, -0.25, 2.2), HIDE), 0, -12, 0),
}, BOULDER_ACCENT)

return table.freeze({
	canyon_common = PEBBLE_PUFF,
	canyon_uncommon = DUSTY_DROWSE,
	canyon_rare = CLIFFSNORER,
	canyon_epic = BOULDERDREAM,
})
