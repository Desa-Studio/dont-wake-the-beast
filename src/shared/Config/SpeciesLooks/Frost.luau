--!strict
-- The looks of the species of Frost: blubber, wool and feathers, all darker than the snow they
-- sleep on.
local BlockKit = require(script.Parent.Parent.BlockKit)

local block, glow, look = BlockKit.block, BlockKit.glow, BlockKit.look
local turned, wedge = BlockKit.turned, BlockKit.wedge
local V = Vector3.new
local RGB = Color3.fromRGB

local INK = RGB(30, 34, 52)
local SNOW = RGB(250, 252, 255)

-- Frosty Flopper: a seal pup as round as a snowball, its tail up in the air and a tuft of ice on
-- its head.
local FLOPPER_ACCENT = RGB(14, 128, 160)
local SEAL, SEAL_DARK, MUZZLE = RGB(104, 138, 180), RGB(68, 96, 140), RGB(244, 238, 226)
local FROSTY_FLOPPER = look({
	block("Torso", V(3, 2, 2.8), V(0, 0, 0), SEAL),
	turned(block("Back", V(2.1, 2.1, 2.5), V(0, 0.45, 0), SEAL_DARK), 0, 0, 45),
	turned(block("Rump", V(2, 1.4, 1.5), V(0, -0.05, 1.7), SEAL), -24, 0, 0),
	block("Head", V(2.3, 1.7, 1.8), V(0, 0.15, -2.1), SEAL),
	block("HeadTop", V(1.7, 0.5, 1.4), V(0, 1.2, -2.1), SEAL),
	block("Nose", V(0.5, 0.35, 0.3), V(0, 0.1, -3.45), INK),
	glow(turned(wedge("Tuft", V(0.35, 1.1, 0.8), V(0, 1.85, -2), FLOPPER_ACCENT), 14, 0, 0)),
}, {
	block("Muzzle", V(0.72, 0.65, 0.6), V(0.37, -0.35, -3.2), MUZZLE),
	turned(block("EyeShut", V(0.6, 0.16, 0.1), V(0.68, 0.4, -3.03), INK), 0, 0, -12),
	turned(block("Flipper", V(1.7, 0.4, 1.1), V(1.9, -0.76, -0.8), SEAL_DARK), 0, -28, 0),
	turned(block("TailFin", V(1.1, 0.35, 1.3), V(0.6, 0.75, 2.75), SEAL_DARK), -40, 38, 0),
	glow(
		turned(
			block("TailTip", V(1.15, 0.4, 0.45), V(1.01, 1.28, 3.27), FLOPPER_ACCENT),
			-40,
			38,
			0
		)
	),
}, FLOPPER_ACCENT)

-- Glacier Grump: a walrus asleep with its frown on, propped on two long tusks of ice, a piece of
-- glacier on its back.
local GRUMP_ACCENT = RGB(16, 104, 176)
local HIDE, HIDE_DARK, WHISKER = RGB(168, 104, 92), RGB(122, 70, 68), RGB(240, 212, 186)
local ICE, ICE_DARK = RGB(168, 212, 240), RGB(118, 172, 216)
local GLACIER_GRUMP = look({
	block("Torso", V(3.4, 2.4, 4), V(0, 0.2, 0.2), HIDE),
	turned(block("Chest", V(2.7, 2.7, 2.4), V(0, 1, -0.7), HIDE), 0, 0, 45),
	block("Rear", V(2.5, 1.5, 1.6), V(0, -0.25, 2.6), HIDE),
	turned(block("Neck", V(2.2, 1.9, 1.4), V(0, 0.5, -2.1), HIDE), 24, 0, 0),
	block("Head", V(2.3, 1.7, 1.8), V(0, 1.4, -2.8), HIDE),
	turned(block("Brow", V(2.4, 0.4, 0.9), V(0, 2.25, -3.4), HIDE_DARK), -12, 0, 0),
	block("Nose", V(0.8, 0.45, 0.4), V(0, 1.55, -4.1), HIDE_DARK),
	turned(block("IceSheet", V(2.6, 0.7, 2.6), V(0, 1.7, 1.3), ICE_DARK), -12, 12, 0),
	turned(wedge("IceFront", V(1.7, 1.7, 1.1), V(-0.2, 2.8, 0.7), ICE), 0, 12, 0),
	turned(wedge("IceBack", V(1.3, 1.3, 1.2), V(0.05, 2.6, 1.8), ICE), 0, 192, 0),
}, {
	block("Whiskers", V(1.05, 0.9, 0.8), V(0.54, 0.95, -4), WHISKER),
	turned(block("EyeShut", V(0.6, 0.16, 0.1), V(0.75, 1.75, -3.73), INK), 0, 0, 12),
	glow(block("Tusk", V(0.42, 1.1, 0.45), V(0.6, 0, -4), GRUMP_ACCENT)),
	glow(turned(wedge("TuskTip", V(0.42, 0.7, 0.45), V(0.6, -0.8, -4), GRUMP_ACCENT), 180, 0, 0)),
	turned(block("Flipper", V(1.9, 0.4, 1.3), V(2.2, -0.8, -1.5), HIDE_DARK), 0, -28, 0),
	turned(block("TailFin", V(1.1, 0.35, 1.4), V(0.7, -0.8, 3.7), HIDE_DARK), 0, 28, 0),
}, GRUMP_ACCENT)

-- Snowdrift Snorer: a yak in wool down to the ground, a drift of snow on its back and icicles
-- where the snow ends.
local SNORER_ACCENT = RGB(30, 84, 196)
local WOOL, WOOL_DARK, YAK_NOSE = RGB(120, 80, 58), RGB(82, 54, 46), RGB(216, 176, 148)
local YAK_HORN, SNOW_SHADE = RGB(240, 226, 196), RGB(198, 218, 242)
local SNOWDRIFT_SNORER = look({
	block("Torso", V(3.8, 2.6, 5.4), V(0, 0.4, 0.5), WOOL),
	block("Hump", V(3.2, 1.3, 2.4), V(0, 2.1, -0.9), WOOL_DARK),
	turned(block("SnowBack", V(3.7, 0.8, 3.2), V(0, 2, 1.7), SNOW_SHADE), -6, 0, 0),
	turned(block("SnowHump", V(3, 0.8, 2.6), V(0, 2.9, -0.5), SNOW), 0, 10, 0),
	turned(wedge("SnowPeak", V(2, 1, 2), V(0.1, 3.7, -0.4), SNOW), 0, 200, 0),
	block("Head", V(2, 1.8, 1.9), V(0, 0.1, -3.3), WOOL),
	turned(block("Fringe", V(2.3, 1, 1.3), V(0, 1.1, -3.7), WOOL_DARK), -10, 0, 0),
	block("Snout", V(1.5, 1, 1), V(0, -0.45, -4.6), YAK_NOSE),
	block("SnowCap", V(1.5, 0.4, 1.1), V(0, 1.7, -3.5), SNOW),
	turned(wedge("Tail", V(1, 1.4, 1.2), V(0, 0, 3.7), WOOL_DARK), 0, 180, 0),
}, {
	turned(block("LockFront", V(0.6, 1.9, 1.5), V(2, -0.1, -1.5), WOOL_DARK), 0, 0, 8),
	turned(block("LockMiddle", V(0.6, 2.1, 1.6), V(2.1, 0, 0.2), WOOL), 0, 0, 8),
	turned(block("LockBack", V(0.6, 1.9, 1.5), V(2, -0.1, 1.9), WOOL_DARK), 0, 0, 8),
	turned(block("HornRoot", V(1.5, 0.6, 0.6), V(1.6, 1.1, -3.3), YAK_HORN), 0, 0, 12),
	turned(block("HornRise", V(0.55, 1.4, 0.55), V(2.4, 1.9, -3.4), YAK_HORN), 0, 0, -8),
	glow(turned(wedge("HornTip", V(0.5, 1.1, 0.55), V(2.4, 3.05, -3.4), SNORER_ACCENT), 0, 90, 8)),
	glow(turned(wedge("IcicleLong", V(0.3, 1.1, 0.5), V(2, 1.2, 1.1), SNORER_ACCENT), 180, 0, 0)),
	glow(turned(wedge("IcicleShort", V(0.3, 0.7, 0.5), V(2, 1.4, 2.4), SNORER_ACCENT), 180, 0, 0)),
}, SNORER_ACCENT)

-- Blizzard Dozer: half owl, half bear: a wide owl's face on a bear's paws, its wings over it like a
-- blanket.
local DOZER_ACCENT = RGB(96, 44, 200)
local FEATHER, FEATHER_DARK, DISC = RGB(84, 104, 154), RGB(52, 64, 106), RGB(222, 228, 244)
local CLAW = RGB(240, 172, 60)
local BLIZZARD_DOZER = look({
	block("Torso", V(4.2, 2.6, 5.4), V(0, 0.3, 1), FEATHER),
	turned(block("Back", V(3.1, 3.1, 4.9), V(0, 1.3, 1), FEATHER_DARK), 0, 0, 45),
	block("Head", V(4, 2.4, 2.2), V(0, 0.8, -2.8), FEATHER),
	block("HeadTop", V(3.2, 0.7, 1.8), V(0, 2.2, -2.7), FEATHER),
	turned(wedge("Beak", V(0.8, 1.3, 1), V(0, 0.4, -4.3), CLAW), -20, 0, 0),
	turned(wedge("Tail", V(2.6, 0.9, 2), V(0, -0.4, 4.6), FEATHER_DARK), 0, 180, 0),
}, {
	turned(block("Disc", V(1.6, 1.6, 0.4), V(1, 0.95, -3.9), DISC), 0, 0, 45),
	turned(block("EyeShut", V(1, 0.2, 0.12), V(1, 0.8, -4.13), INK), 0, 0, -10),
	glow(turned(block("Brow", V(1.9, 0.32, 0.4), V(1.1, 1.95, -3.95), DOZER_ACCENT), 0, 0, 24)),
	turned(wedge("Ear", V(0.8, 1.8, 1.4), V(1.7, 2.9, -2.7), FEATHER_DARK), 0, 90, -12),
	turned(block("WingTop", V(0.8, 2.2, 4), V(2.3, 1, 1), FEATHER), 0, 0, 20),
	glow(block("WingEdge", V(0.4, 0.3, 4.2), V(2.85, 0.1, 1.2), DOZER_ACCENT)),
	block("WingLow", V(0.6, 1.2, 4.4), V(2.8, -0.4, 1.3), FEATHER_DARK),
	turned(wedge("WingTip", V(0.6, 1.2, 2), V(2.6, -0.4, 4.4), FEATHER_DARK), 0, 172, 0),
	block("Paw", V(1.5, 0.9, 1.8), V(1.4, -0.55, -4.2), FEATHER_DARK),
	block("Claws", V(1.2, 0.35, 0.4), V(1.4, -0.8, -5.2), CLAW),
}, DOZER_ACCENT)

return table.freeze({
	frost_common = FROSTY_FLOPPER,
	frost_uncommon = GLACIER_GRUMP,
	frost_rare = SNOWDRIFT_SNORER,
	frost_epic = BLIZZARD_DOZER,
})
