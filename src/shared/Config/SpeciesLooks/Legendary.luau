--!strict
-- The looks of the Legendary species: bigger than any other beast, golden, and unmistakable from
-- afar.
local BlockTypes = require(script.Parent.Parent.Parent.Types.Block)
local BlockKit = require(script.Parent.Parent.BlockKit)

local block, glow, look = BlockKit.block, BlockKit.glow, BlockKit.look
local turned, wedge = BlockKit.turned, BlockKit.wedge
local V = Vector3.new
local RGB = Color3.fromRGB

local GOLD, GOLD_DARK, CREAM = RGB(255, 200, 70), RGB(206, 146, 42), RGB(255, 228, 160)

-- Dawnmane: a golden lion asleep on its paws, its mane a rising sun.
local DAWN_ACCENT = RGB(200, 104, 12)

-- One ray of the mane, `angle` degrees from straight up, round the back of the head.
local function ray(name: string, angle: number, length: number): BlockTypes.Block
	local turn = CFrame.fromOrientation(0, 0, math.rad(-angle))
	local at = V(0, 1, -2.9) + turn:VectorToWorldSpace(V(0, 2 + length / 2, 0))
	-- On its side, the wedge shows its point to whoever looks at the face.
	return glow(turned(wedge(name, V(0.6, length, 1.4), at, DAWN_ACCENT), angle, 90, 0))
end

local DAWNMANE = look({
	block("Torso", V(3.6, 2, 6.4), V(0, 0, 1), GOLD),
	turned(wedge("Back", V(3.4, 1.8, 6), V(0, 1.9, 1), GOLD), 0, 180, 0),
	block("ManeCore", V(3.6, 3.6, 1.6), V(0, 0.9, -2.6), GOLD_DARK),
	turned(block("ManeTurned", V(3, 3, 1.4), V(0, 1, -2.6), GOLD_DARK), 0, 0, 45),
	block("Head", V(2.4, 2, 1.8), V(0, 0.7, -4), GOLD),
	wedge("Snout", V(1.5, 1.1, 1.2), V(0, 0.2, -5.4), CREAM),
	block("Chin", V(1.4, 0.5, 1.4), V(0, -0.35, -5), CREAM),
	turned(block("Tail", V(0.6, 0.6, 2.8), V(-1.6, -0.7, 4.6), GOLD), 0, 62, 0),
	glow(turned(wedge("TailTuft", V(1.1, 1, 1.6), V(-3.4, -0.5, 3.4), DAWN_ACCENT), 0, 30, 0)),
	ray("RayTop", 0, 2.6),
}, {
	ray("RayHigh", 36, 2.2),
	ray("RaySide", 72, 2.2),
	ray("RayLow", 106, 1.8),
	turned(block("EyeShut", V(0.7, 0.16, 0.1), V(0.65, 0.95, -4.93), RGB(96, 56, 20)), 0, 0, -10),
	turned(wedge("Ear", V(0.7, 0.8, 0.5), V(0.95, 1.9, -3.9), GOLD), 0, 0, -20),
	block("Paw", V(1.1, 0.8, 3.2), V(1.1, -0.6, -4.8), GOLD),
	turned(block("Haunch", V(1.5, 2.2, 2.8), V(1.9, 0.1, 2.6), GOLD), 0, -10, 0),
}, DAWN_ACCENT)

-- Mire Monarch: a golden hydra of the mud: three heads asleep, the middle one high over the others,
-- each under its crown.
local MIRE_ACCENT = RGB(34, 140, 30)
local MIRE_MONARCH = look({
	block("Torso", V(4.4, 2.2, 6), V(0, 0.1, 1), GOLD),
	turned(block("Back", V(3, 3, 5.4), V(0, 0.9, 1), GOLD_DARK), 0, 0, 45),
	turned(block("NeckRoot", V(1.7, 3.4, 1.7), V(0, 2.4, -2), GOLD), -14, 0, 0),
	turned(block("NeckTop", V(1.5, 2.4, 1.5), V(0, 4.4, -2.9), GOLD), 34, 0, 0),
	glow(turned(block("Throat", V(1.2, 1.6, 0.4), V(0, 2.6, -2.9), MIRE_ACCENT), -14, 0, 0)),
	turned(block("Head", V(1.9, 1.3, 1.9), V(0, 4.9, -4.1), GOLD), -20, 0, 0),
	turned(wedge("Snout", V(1.5, 1, 1.8), V(0, 4.2, -5.7), CREAM), -20, 0, 0),
	glow(turned(wedge("Crown", V(0.5, 1.7, 1), V(0, 6.2, -3.9), MIRE_ACCENT), -14, 0, 0)),
	turned(block("TailRoot", V(2.2, 1.6, 2.6), V(0.3, -0.2, 4.8), GOLD), 0, 16, 0),
	turned(wedge("TailTip", V(1.4, 1.2, 3.2), V(1.6, -0.4, 7), GOLD_DARK), 0, 212, 0),
	glow(wedge("CrestFront", V(0.4, 1.2, 1.3), V(0, 3.4, 0.2), MIRE_ACCENT)),
	glow(wedge("CrestBack", V(0.4, 1.1, 1.3), V(0, 3.3, 2.2), MIRE_ACCENT)),
}, {
	glow(
		turned(wedge("CrownPoint", V(0.4, 1.3, 0.8), V(0.7, 5.9, -3.9), MIRE_ACCENT), -14, 0, -24)
	),
	turned(block("SideNeck", V(1.4, 1.4, 3), V(2.5, -0.1, -2.8), GOLD), 0, -28, 0),
	turned(block("SideHead", V(1.7, 1.2, 1.7), V(3.3, -0.35, -4.7), GOLD), 0, -8, 0),
	turned(wedge("SideSnout", V(1.4, 0.9, 1.6), V(3.4, -0.5, -6.2), CREAM), 0, -4, 0),
	glow(turned(wedge("SideCrown", V(0.45, 1.3, 0.9), V(3.3, 0.8, -4.5), MIRE_ACCENT), 0, -8, 0)),
	turned(block("Leg", V(1.5, 1.3, 2.4), V(2.5, -0.35, 2.6), GOLD), 0, -14, 0),
}, MIRE_ACCENT)

-- Snoozelord: a golden colossus inside its shell, a spiral as high as a hill with magma between its
-- turns. Its horned head and its arms lie on the ground before it.
local MAGMA = RGB(200, 62, 10)
local SNOOZELORD = look({
	block("Torso", V(5.8, 2, 5.8), V(0, 0, 0.8), GOLD_DARK),
	turned(block("TurnLow", V(5.6, 1.8, 5.6), V(0, 0.6, 0.8), GOLD), 0, 45, 0),
	glow(turned(block("MagmaLow", V(4.9, 0.5, 4.9), V(0, 1.6, 0.8), MAGMA), 0, 20, 0)),
	turned(block("TurnMiddle", V(4.7, 1.5, 4.7), V(0.1, 2.5, 0.9), GOLD_DARK), 4, 20, 0),
	glow(turned(block("MagmaMiddle", V(3.6, 0.5, 3.6), V(0.1, 3.4, 0.9), MAGMA), 4, 55, 0)),
	turned(block("TurnHigh", V(3.5, 1.4, 3.5), V(0.2, 4.2, 1), GOLD), 8, 62, 0),
	glow(turned(block("MagmaHigh", V(2.4, 0.5, 2.4), V(0.3, 5, 1.1), MAGMA), 8, 10, 0)),
	turned(block("TurnTop", V(2.3, 1.2, 2.3), V(0.3, 5.7, 1.2), GOLD_DARK), 12, 25, 0),
	turned(wedge("Tip", V(1.2, 1.8, 1.4), V(0.4, 7.1, 1.4), GOLD), 12, 25, 0),
	block("Head", V(2.8, 1.8, 2.4), V(0, -0.05, -3.4), GOLD),
	wedge("Snout", V(2.2, 1.4, 1.6), V(0, -0.25, -5.4), CREAM),
}, {
	turned(block("EyeShut", V(0.8, 0.16, 0.1), V(0.8, 0.62, -4.62), RGB(96, 56, 20)), 0, 0, -10),
	turned(block("HornRoot", V(1.4, 0.8, 0.8), V(1.8, 1, -3.2), GOLD_DARK), 0, 0, 24),
	turned(wedge("HornTip", V(0.8, 2, 0.8), V(2.5, 2.2, -3.2), CREAM), 0, 0, -12),
	turned(block("Arm", V(1.4, 1.3, 3.4), V(3.4, -0.35, -2), GOLD), 0, 20, 0),
	turned(wedge("Claw", V(1.4, 1, 1.8), V(2.8, -0.5, -4.4), CREAM), 0, 8, 0),
}, MAGMA)

-- Aurora Slumberer: a golden stag with a dragon's tail, its chin on its knees. Its antlers and the
-- fins of its back shine like the aurora: green, then blue, then violet.
local AURORA_ACCENT = RGB(16, 146, 84)
local AURORA_BLUE, AURORA_VIOLET = RGB(18, 104, 190), RGB(124, 40, 190)
local AURORA_SLUMBERER = look({
	block("Torso", V(3.2, 2.2, 6), V(0, 0.1, 1.2), GOLD),
	turned(block("Back", V(2.4, 2.4, 5.6), V(0, 0.7, 1.2), GOLD_DARK), 0, 0, 45),
	turned(block("Neck", V(1.9, 2, 3), V(0, 1.1, -2.6), GOLD), -16, 0, 0),
	block("Ruff", V(2.5, 1.9, 1.2), V(0, 0, -2.5), CREAM),
	block("Head", V(1.8, 1.6, 1.9), V(0, 0.7, -4.6), GOLD),
	block("Snout", V(1.15, 0.95, 1.3), V(0, 0.35, -6.1), CREAM),
	block("NoseTip", V(0.7, 0.36, 0.2), V(0, 0.66, -6.8), RGB(96, 56, 20)),
	glow(wedge("FinFront", V(0.4, 1.5, 1.6), V(0, 2.9, -0.4), AURORA_ACCENT)),
	glow(wedge("FinBack", V(0.4, 1.3, 1.6), V(0, 2.8, 1.8), AURORA_BLUE)),
	turned(block("TailRoot", V(1.7, 1.3, 3), V(0.8, -0.3, 5.2), GOLD), 0, 30, 0),
	turned(block("TailMiddle", V(1.2, 1, 2.8), V(2.8, -0.45, 6.6), GOLD), 0, 72, 0),
	glow(turned(wedge("TailFin", V(0.5, 2, 2), V(4.8, 0.1, 6.5), AURORA_VIOLET), 0, 95, 0)),
}, {
	glow(
		turned(block("AntlerRoot", V(0.55, 2.2, 0.55), V(1.2, 2.3, -4.2), AURORA_ACCENT), 0, 0, -38)
	),
	glow(turned(block("AntlerBeam", V(0.5, 2.6, 0.5), V(2.1, 4.2, -4), AURORA_BLUE), 0, 0, -8)),
	glow(turned(wedge("AntlerTip", V(0.5, 1.8, 0.7), V(2.1, 6.2, -4), AURORA_VIOLET), 0, 90, 10)),
	glow(turned(wedge("TineLow", V(0.45, 1.5, 0.6), V(1.5, 2.9, -5), AURORA_ACCENT), -40, 0, -10)),
	glow(turned(wedge("TineHigh", V(0.45, 1.7, 0.6), V(3, 4.6, -4), AURORA_VIOLET), 0, 90, -44)),
	turned(wedge("Ear", V(0.4, 0.7, 1.2), V(1.3, 1.1, -4), GOLD_DARK), 0, 60, 0),
	turned(block("EyeShut", V(0.1, 0.16, 0.7), V(0.92, 0.9, -5), RGB(96, 56, 20)), -10, 0, 0),
	turned(block("ForeLeg", V(0.9, 0.8, 3), V(1.2, -0.6, -4.2), GOLD_DARK), 0, 8, 0),
	turned(block("Haunch", V(1.4, 2.1, 2.8), V(1.7, 0.05, 3), GOLD), 0, -10, 0),
}, AURORA_ACCENT)

-- Eruption King: a golden ape with a lion's mane and a crown, slumped on its arms; the crater on
-- its back drips lava while it snores.
local ERUPTION_ACCENT = RGB(210, 60, 8)
local MANE, CRATER, CRATER_DARK = RGB(126, 58, 36), RGB(92, 70, 74), RGB(62, 48, 54)
local ERUPTION_KING = look({
	block("Torso", V(4.6, 3, 4.6), V(0, 0.5, 1.8), GOLD),
	block("Shoulders", V(5.4, 2.6, 2.6), V(0, 1.3, -0.6), GOLD),
	turned(block("CraterLow", V(4.4, 1.4, 4.2), V(0, 2.9, 1.2), CRATER_DARK), 0, 12, 0),
	turned(block("CraterHigh", V(3.2, 1.3, 3), V(0, 4.1, 1.2), CRATER), 0, 40, 0),
	glow(turned(block("Lava", V(2.1, 0.5, 2.1), V(0, 4.75, 1.2), ERUPTION_ACCENT), 0, 40, 0)),
	block("ManeCore", V(4.2, 3.6, 1.4), V(0, 1.1, -2.4), MANE),
	turned(block("ManeTurned", V(3.7, 3.7, 1.2), V(0, 1.4, -2.5), MANE), 0, 0, 45),
	block("Head", V(2.5, 2, 1.6), V(0, 0.9, -3.7), GOLD),
	block("Snout", V(2, 1.1, 1), V(0, 0.2, -4.8), CREAM),
	block("Crown", V(2.7, 0.6, 1.8), V(0, 2.1, -3.7), GOLD_DARK),
	glow(turned(wedge("CrownTop", V(0.6, 1.5, 0.8), V(0, 3.1, -4.2), ERUPTION_ACCENT), 0, 180, 0)),
	turned(block("Tail", V(0.6, 0.6, 3), V(-2, -0.6, 4.8), GOLD), 0, -50, 0),
	turned(block("TailTuft", V(1.2, 1, 1.4), V(-3.6, -0.5, 5.8), MANE), 0, -50, 0),
}, {
	glow(turned(wedge("CrownPoint", V(0.6, 1.3, 0.9), V(0.95, 3, -4), ERUPTION_ACCENT), 0, 90, 0)),
	glow(turned(block("Drip", V(0.6, 2.2, 0.4), V(0.9, 3.5, -0.6), ERUPTION_ACCENT), 24, 0, 0)),
	turned(block("EyeShut", V(0.8, 0.18, 0.1), V(0.65, 1.1, -4.53), RGB(96, 56, 20)), 0, 0, -10),
	turned(block("Arm", V(1.6, 2.6, 1.9), V(3, 0.4, -1.4), GOLD), 0, 0, -8),
	turned(block("Forearm", V(1.5, 1.2, 3.2), V(2.6, -0.4, -3.6), GOLD), 0, 16, 0),
	turned(block("Fist", V(1.6, 1.3, 1.3), V(2, -0.35, -5.5), CREAM), 0, 16, 0),
	turned(block("Foot", V(1.6, 1.6, 2.4), V(2.6, -0.2, 3), GOLD_DARK), 0, -14, 0),
}, ERUPTION_ACCENT)

return table.freeze({
	meadow_legendary = DAWNMANE,
	swamp_legendary = MIRE_MONARCH,
	canyon_legendary = SNOOZELORD,
	frost_legendary = AURORA_SLUMBERER,
	volcano_legendary = ERUPTION_KING,
})
