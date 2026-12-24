--!strict
-- PlotLooks/Carved: the pen from the fourth rebirth: low walls of carved bone with signs that glow,
-- totems along them, a fossil over the gate and a giant skull with three horns that watches from the slope.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local BONE = Color3.fromRGB(243, 230, 196)
local SHADE = Color3.fromRGB(196, 170, 122)
local CLAY = Color3.fromRGB(150, 92, 56)
-- The engine lights neon to about twice its colour: written dark, or it burns out to white.
local SIGNS = Color3.fromRGB(16, 140, 132)

local DARK = Color3.fromRGB(74, 46, 34)

local block, glow, turned = BlockKit.block, BlockKit.glow, BlockKit.turned

-- The skull that watches the pen from the slope, from the middle of its foot: a frill with knobs, three
-- horns and eyes that are lit.
local GIANT = Kit.join({
	{
		block("Frill", Vector3.new(25, 12, 2.6), Vector3.new(0, 14, 5), BONE),
		block("FrillTop", Vector3.new(17, 6, 2.6), Vector3.new(0, 22, 5), BONE),
		block("FrillKnob", Vector3.new(3.6, 3.6, 3.4), Vector3.new(0, 26, 5), CLAY),
		block("Face", Vector3.new(11, 11, 9), Vector3.new(0, 8.5, 0), SHADE),
		block("Snout", Vector3.new(7.6, 6.6, 6), Vector3.new(0, 4.6, -6), BONE),
		turned(block("NoseHorn", Vector3.new(2, 5, 2), Vector3.new(0, 9.4, -7.6), CLAY), -18, 0, 0),
	},
	Kit.both({
		block("FrillKnob", Vector3.new(3.6, 3.6, 3.4), Vector3.new(9.4, 23.6, 5), CLAY),
		block("FrillKnob", Vector3.new(3.6, 3.6, 3.4), Vector3.new(13, 16, 5), CLAY),
		block("Socket", Vector3.new(3.4, 3.4, 0.8), Vector3.new(3.4, 9.8, -4.4), DARK),
		glow(block("GiantEye", Vector3.new(1.7, 1.7, 0.8), Vector3.new(3.4, 9.6, -4.8), SIGNS)),
		turned(block("Horn", Vector3.new(2.8, 9, 2.8), Vector3.new(4.8, 17, -3), CLAY), -28, 0, -8),
		turned(
			block("HornTip", Vector3.new(1.7, 7.4, 1.7), Vector3.new(5.6, 24, -5.4), CLAY),
			-8,
			0,
			-4
		),
	}),
})

local Carved: PlotLook.Look = table.freeze({
	From = 4,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 2.1, Thick = 1.3, Tall = 4.2, Color = SHADE }),
			Kit.rail({ Up = 2.7, Thick = 1.4, Tall = 0.45, Color = SIGNS, Glows = true }),
			Kit.rail({ Up = 4.5, Thick = 1.8, Tall = 0.8, Color = BONE }),
			Kit.sidePosts("odd", function()
				return {
					block("Totem", Vector3.new(2, 8.4, 2), Vector3.new(0, 4.2, 0), BONE),
					block("TotemHead", Vector3.new(2.8, 2.8, 2.8), Vector3.new(0, 9.4, 0), SHADE),
					glow(
						block("TotemEyes", Vector3.new(3, 0.6, 1.9), Vector3.new(0, 9.8, 0), SIGNS)
					),
				}
			end),
			Kit.edge(CLAY),
			Kit.lamps(CLAY, SIGNS),
			Kit.shifted(GIANT, Vector3.new(0, 4, 60)),
		}),
		{},
		{ Kit.piece("Ammonite", Vector3.new(0, 14.8, 1.2), 0.42, 90) }
	),
	Token = Kit.set({}, {}, { Kit.piece("Ammonite", Vector3.new(0, 0, 0.3), 0.16, 90) }),
})

return Carved
