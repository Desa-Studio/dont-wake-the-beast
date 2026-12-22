--!strict
-- The looks of the species of Meadow: grass and burrows.
local BlockKit = require(script.Parent.Parent.BlockKit)

local block, glow, look = BlockKit.block, BlockKit.glow, BlockKit.look
local turned, wedge = BlockKit.turned, BlockKit.wedge
local V = Vector3.new
local RGB = Color3.fromRGB

-- Meadow Snoozer: a small round green dozer with a glowing nose.
local SNOOZER_ACCENT = RGB(120, 255, 200)
local SNOOZER = look({
	block("Torso", V(3, 2, 3.4), V(0, 0, 0), RGB(140, 206, 104)),
	block("Head", V(2.2, 2, 2), V(0, 0.6, -2.2), RGB(140, 206, 104)),
	glow(block("Nose", V(0.8, 0.6, 0.4), V(0, 0.3, -3.4), SNOOZER_ACCENT)),
	block("LeftEar", V(0.5, 0.8, 0.4), V(-0.7, 1.9, -2.2), RGB(86, 150, 70)),
	block("RightEar", V(0.5, 0.8, 0.4), V(0.7, 1.9, -2.2), RGB(86, 150, 70)),
	block("Tail", V(0.6, 0.6, 1), V(0, 0.5, 2.2), RGB(86, 150, 70)),
}, {}, SNOOZER_ACCENT)

-- Dandy Dozer: a yellow fluff with a mane and a glowing puff on its tail.
local DOZER_ACCENT = RGB(255, 244, 150)
local DOZER = look({
	block("Torso", V(3.2, 2.2, 4), V(0, 0.1, 0), RGB(240, 196, 72)),
	block("Mane", V(3.6, 2.8, 1.2), V(0, 0.6, -1.9), RGB(255, 226, 120)),
	block("Head", V(2.2, 2, 2), V(0, 0.8, -3), RGB(240, 196, 72)),
	block("Snout", V(1.2, 0.8, 0.6), V(0, 0.4, -4.2), RGB(250, 170, 130)),
	glow(block("Puff", V(1.2, 1.2, 1.2), V(0, 1, 2.6), DOZER_ACCENT)),
}, {}, DOZER_ACCENT)

-- Snorehorn: a heavy blue-grey sleeper with a glowing horn.
local SNOREHORN_ACCENT = RGB(110, 190, 255)
local SNOREHORN = look({
	block("Torso", V(3.6, 2.6, 4.6), V(0, 0.3, 0), RGB(104, 124, 150)),
	block("Head", V(2.6, 2.2, 2.4), V(0, 0.7, -3.2), RGB(104, 124, 150)),
	glow(block("Horn", V(0.6, 1.6, 0.6), V(0, 2.4, -3.6), SNOREHORN_ACCENT)),
	block("LeftEar", V(0.8, 0.5, 0.5), V(-1.4, 1.6, -3), RGB(70, 86, 110)),
	block("RightEar", V(0.8, 0.5, 0.5), V(1.4, 1.6, -3), RGB(70, 86, 110)),
	block("Tail", V(0.8, 0.8, 1.2), V(0, 0.8, 2.8), RGB(70, 86, 110)),
}, {}, SNOREHORN_ACCENT)

-- Thundernap: a storm bison lying on its belly, its chin on the ground: huge shoulders, a dark
-- mane, horns that point forward and a glowing bolt down its hump.
local THUNDERNAP_ACCENT = RGB(36, 84, 210)
local STORM, MANE = RGB(108, 94, 150), RGB(66, 56, 98)
local HORN = RGB(222, 214, 196)
local THUNDERNAP = look({
	block("Torso", V(3.4, 2, 6), V(0, 0, 0.6), STORM),
	turned(wedge("HumpBack", V(3.2, 2.6, 4.2), V(0, 2.2, 1.1), STORM), 0, 180, 0),
	wedge("HumpFront", V(3.6, 2.6, 2), V(0, 2.2, -2), MANE),
	block("Shoulders", V(4.4, 2.2, 2.6), V(0, 0.2, -1.4), MANE),
	turned(block("Mane", V(3, 2.4, 1.6), V(0, 0.4, -3), MANE), -18, 0, 0),
	block("Head", V(2.2, 1.7, 1.8), V(0, -0.1, -4), STORM),
	wedge("Snout", V(1.7, 1.2, 1.1), V(0, -0.4, -5.4), MANE),
	-- The bolt runs down the slope of the hump in three strokes.
	glow(
		turned(block("BoltTop", V(0.5, 0.3, 1.5), V(0.35, 2.85, 0.1), THUNDERNAP_ACCENT), 32, 28, 0)
	),
	glow(
		turned(
			block("BoltMiddle", V(0.5, 0.3, 1.5), V(-0.1, 2.25, 1.1), THUNDERNAP_ACCENT),
			32,
			-34,
			0
		)
	),
	glow(
		turned(block("BoltEnd", V(0.5, 0.3, 1.5), V(0.3, 1.55, 2.2), THUNDERNAP_ACCENT), 32, 28, 0)
	),
	turned(wedge("Tail", V(0.5, 0.6, 1.8), V(0.7, -0.5, 4.3), MANE), 0, 200, 0),
}, {
	turned(block("HornRoot", V(1.1, 0.5, 0.5), V(1.5, 0.9, -3.9), HORN), 0, 0, 18),
	turned(wedge("HornTip", V(0.5, 0.5, 1.5), V(2.1, 1.3, -4.7), HORN), 22, 12, 0),
	turned(block("Foreleg", V(0.9, 0.8, 2.2), V(1.8, -0.6, -2.4), STORM), 0, 12, 0),
	turned(block("Haunch", V(1.1, 1.6, 2.2), V(1.6, -0.2, 2.5), STORM), 0, -10, 0),
}, THUNDERNAP_ACCENT)

return table.freeze({
	meadow_common = SNOOZER,
	meadow_uncommon = DOZER,
	meadow_rare = SNOREHORN,
	meadow_epic = THUNDERNAP,
})
