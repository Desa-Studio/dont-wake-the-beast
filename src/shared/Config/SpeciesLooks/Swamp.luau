--!strict
-- The looks of the species of Swamp: amphibians, reptiles and mud.
local BlockKit = require(script.Parent.Parent.BlockKit)

local block, glow, look = BlockKit.block, BlockKit.glow, BlockKit.look
local turned, wedge = BlockKit.turned, BlockKit.wedge
local V = Vector3.new
local RGB = Color3.fromRGB

-- Mudnapper: a slug of mud as thick as a log, curled up on itself, with lime specks on its sides.
local MUD_ACCENT = RGB(84, 140, 12)
local MUD, CRUST = RGB(122, 90, 60), RGB(166, 132, 88)
local MUDNAPPER = look({
	block("Torso", V(2.2, 1.6, 1.9), V(0, -0.2, 1.3), MUD),
	turned(block("CoilRight", V(1.8, 1.6, 1.9), V(1.4, -0.2, 0.2), MUD), 0, 65, 0),
	turned(block("CoilFront", V(1.7, 1.5, 1.8), V(0.7, -0.25, -1.2), MUD), 0, 130, 0),
	turned(block("CoilLeft", V(1.8, 1.4, 1.9), V(-1.4, -0.3, 0.5), MUD), 0, -50, 0),
	turned(wedge("Tail", V(1.2, 1, 2.2), V(-1.3, -0.5, -1.1), MUD), 0, 25, 0),
	-- The head lies on the coil, with its round mouth.
	turned(block("Head", V(1.6, 1.2, 1.9), V(-0.2, 0.7, -0.5), CRUST), 8, 35, 0),
	turned(block("StalkRight", V(0.24, 1.1, 0.24), V(-0.2, 1.6, -1.2), CRUST), -34, 35, -26),
	turned(block("StalkLeft", V(0.24, 1.1, 0.24), V(-1, 1.6, -0.65), CRUST), -34, 35, 26),
	glow(block("StalkTipRight", V(0.45, 0.45, 0.45), V(-0.05, 2.05, -1.65), MUD_ACCENT)),
	glow(block("StalkTipLeft", V(0.45, 0.45, 0.45), V(-1.55, 2.05, -0.65), MUD_ACCENT)),
	turned(block("Mouth", V(1, 0.7, 0.3), V(-0.8, 0.6, -1.4), RGB(60, 34, 36)), 8, 35, 0),
	turned(wedge("RidgeBack", V(0.6, 0.7, 1.5), V(0, 0.85, 1.5), CRUST), 0, 90, 0),
	turned(wedge("RidgeRight", V(0.6, 0.7, 1.4), V(1.5, 0.85, 0.2), CRUST), 0, 155, 0),
	turned(wedge("RidgeLeft", V(0.6, 0.6, 1.3), V(-1.5, 0.65, 0.6), CRUST), 0, 40, 0),
	glow(block("SpeckBack", V(0.45, 0.45, 0.3), V(0.5, 0, 2.2), MUD_ACCENT)),
	glow(block("SpeckBackLeft", V(0.45, 0.45, 0.3), V(-0.5, 0, 2.2), MUD_ACCENT)),
	glow(turned(block("SpeckRight", V(0.45, 0.45, 0.3), V(2.3, 0, 0.1), MUD_ACCENT), 0, 75, 0)),
	glow(turned(block("SpeckFront", V(0.45, 0.45, 0.3), V(1.3, 0, -1.9), MUD_ACCENT), 0, -40, 0)),
	glow(turned(block("SpeckLeft", V(0.45, 0.45, 0.3), V(-2.2, 0, 0.8), MUD_ACCENT), 0, -70, 0)),
}, {}, MUD_ACCENT)

-- Bogsnore: an armoured bullfrog that sits asleep on its haunches, warts of bone down its back,
-- a mouth from side to side and a glowing sac under it.
local BOG_ACCENT = RGB(16, 118, 108)
local FROG, BELLY, WART = RGB(100, 118, 62), RGB(176, 168, 108), RGB(214, 204, 172)
local BOGSNORE = look({
	block("Torso", V(3.2, 2, 3), V(0, 0, 0.2), FROG),
	turned(wedge("Back", V(3, 1.5, 3), V(0, 1.75, 0.4), FROG), 0, 180, 0),
	block("Jaw", V(3.7, 0.5, 1.9), V(0, 0.75, -1.6), BELLY),
	wedge("Head", V(3.6, 1.4, 2), V(0, 1.7, -1.6), FROG),
	glow(turned(block("Sac", V(1.6, 1.6, 1.4), V(0, 0.1, -1.9), BOG_ACCENT), 0, 0, 45)),
	turned(wedge("WartTop", V(0.7, 0.8, 0.8), V(0, 2.35, 0.2), WART), 0, 180, 0),
	turned(wedge("WartEnd", V(0.7, 0.7, 0.8), V(0, 1.45, 1.6), WART), 0, 180, 0),
}, {
	block("EyeLid", V(0.9, 0.9, 1), V(1.25, 2.3, -1.1), FROG),
	block("EyeShut", V(0.7, 0.14, 0.1), V(1.25, 2.2, -1.63), RGB(44, 48, 30)),
	turned(block("Haunch", V(1.3, 1.8, 2.4), V(1.8, -0.1, 0.8), FROG), 0, -18, 0),
	turned(wedge("HindFoot", V(1.1, 0.5, 1.6), V(2.1, -0.75, -0.8), BELLY), 0, -25, 0),
	turned(block("ForeLeg", V(0.7, 1.5, 0.8), V(1.5, -0.25, -1.5), FROG), 12, -10, 0),
	turned(wedge("Wart", V(0.6, 0.7, 0.7), V(0.95, 1.75, 0.9), WART), 0, 180, 0),
}, BOG_ACCENT)

-- Mossy Mumbler: a snapping turtle whose shell is an islet: moss, a rotten stump and glowing
-- mushrooms. It sleeps half inside it, its hooked beak on the ground.
local MOSS_ACCENT = RGB(18, 124, 86)
local SHELL, MOSS, SKIN = RGB(96, 78, 58), RGB(94, 134, 58), RGB(132, 122, 84)
local STUMP = RGB(122, 90, 62)
local MOSSY_MUMBLER = look({
	block("Torso", V(4.2, 1.6, 4.8), V(0, -0.1, 0.3), SHELL),
	turned(block("Shell", V(3.9, 1.7, 3.9), V(0, 0.6, 0.3), SHELL), 0, 45, 0),
	turned(block("Dome", V(3.3, 1.2, 3.5), V(0, 1.6, 0.3), MOSS), 0, 12, 0),
	turned(block("DomeTop", V(2.3, 0.9, 2.3), V(-0.2, 2.3, 0.5), MOSS), 0, 50, 0),
	turned(block("Stump", V(1, 1.6, 1), V(0.6, 3.2, 0.9), STUMP), 6, 20, -8),
	turned(wedge("StumpTop", V(1, 0.7, 1), V(0.72, 4.3, 0.98), STUMP), 6, 20, -8),
	block("StemTall", V(0.35, 1.1, 0.35), V(-0.9, 2.9, 0), RGB(226, 220, 200)),
	glow(turned(block("CapTall", V(1.3, 0.45, 1.3), V(-0.9, 3.5, 0), MOSS_ACCENT), 8, 20, 8)),
	block("StemLow", V(0.3, 0.7, 0.3), V(0.5, 2.5, -1), RGB(226, 220, 200)),
	glow(turned(block("CapLow", V(1, 0.4, 1), V(0.5, 2.95, -1), MOSS_ACCENT), -8, 40, 0)),
	glow(turned(block("CapSide", V(0.8, 0.35, 0.8), V(-1.5, 1.95, 1.7), MOSS_ACCENT), 0, 15, 20)),
	block("Head", V(1.7, 1.2, 1.4), V(0, -0.4, -2.7), SKIN),
	wedge("Beak", V(1.4, 1.1, 1.3), V(0, -0.4, -4), SKIN),
	turned(wedge("Tail", V(0.9, 0.8, 1.9), V(0, -0.6, 3.5), SKIN), 0, 180, 0),
	turned(wedge("TailSpike", V(0.4, 0.7, 0.8), V(0, 0, 3.2), SHELL), 0, 180, 0),
}, {
	turned(block("ForeLeg", V(1.1, 0.8, 1.4), V(2, -0.6, -1.9), SKIN), 0, -30, 0),
	turned(block("HindLeg", V(1.1, 0.8, 1.3), V(2, -0.6, 2.2), SKIN), 0, 30, 0),
}, MOSS_ACCENT)

-- Gloomgator: a long black alligator flat on its belly, its tail curved to one side, fangs over
-- its lip and a double crest of glowing plates.
local GLOOM_ACCENT = RGB(100, 34, 176)
local GATOR, SCUTE, JAW = RGB(52, 56, 66), RGB(38, 40, 50), RGB(150, 144, 116)
local GLOOMGATOR = look({
	block("Torso", V(2.8, 1.7, 5), V(0, -0.15, 0), GATOR),
	block("Back", V(1.8, 0.5, 4.6), V(0, 0.85, 0.1), SCUTE),
	block("Head", V(2.2, 1.2, 1.6), V(0, -0.3, -3.2), GATOR),
	wedge("Snout", V(1.7, 0.8, 3), V(0, -0.2, -5.4), GATOR),
	block("Jaw", V(1.8, 0.4, 4), V(0, -0.8, -5), JAW),
	turned(block("TailRoot", V(1.8, 1.3, 2.4), V(0.2, -0.35, 3.4), GATOR), 0, 14, 0),
	turned(block("TailMiddle", V(1.2, 1, 2.4), V(1.1, -0.5, 5.3), GATOR), 0, 36, 0),
	turned(wedge("TailTip", V(0.8, 0.8, 2.6), V(2.8, -0.6, 6.7), GATOR), 0, 240, 0),
	glow(turned(wedge("PlateTail", V(0.3, 0.8, 1), V(0.4, 0.6, 3.5), GLOOM_ACCENT), 0, 14, 0)),
	glow(turned(wedge("PlateTailEnd", V(0.3, 0.7, 0.9), V(1.2, 0.3, 5.2), GLOOM_ACCENT), 0, 36, 0)),
}, {
	glow(turned(wedge("PlateFront", V(0.3, 1, 1.1), V(0.65, 1.5, -1.5), GLOOM_ACCENT), 0, 0, -14)),
	glow(
		turned(wedge("PlateMiddle", V(0.3, 1.2, 1.2), V(0.65, 1.6, 0.1), GLOOM_ACCENT), 0, 0, -14)
	),
	glow(turned(wedge("PlateBack", V(0.3, 1, 1.1), V(0.65, 1.5, 1.7), GLOOM_ACCENT), 0, 0, -14)),
	block("Brow", V(0.6, 0.5, 0.8), V(0.7, 0.5, -3.3), SCUTE),
	turned(wedge("Fang", V(0.2, 0.5, 0.3), V(0.88, -0.6, -5.2), RGB(240, 236, 220)), 180, 0, 0),
	turned(block("ForeLeg", V(1.6, 0.6, 0.8), V(1.8, -0.7, -1.7), GATOR), 0, 30, 0),
	turned(block("HindLeg", V(1.7, 0.6, 0.9), V(1.8, -0.7, 1.6), GATOR), 0, -28, 0),
}, GLOOM_ACCENT)

return table.freeze({
	swamp_common = MUDNAPPER,
	swamp_uncommon = BOGSNORE,
	swamp_rare = MOSSY_MUMBLER,
	swamp_epic = GLOOMGATOR,
})
