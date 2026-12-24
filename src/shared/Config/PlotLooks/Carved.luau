--!strict
-- PlotLooks/Carved: the pen from the fourth rebirth: low walls of carved bone with signs that glow,
-- totems along them, a fossil over the gate and a skull with three horns that watches from behind.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local BONE = Color3.fromRGB(243, 230, 196)
local SHADE = Color3.fromRGB(196, 170, 122)
local CLAY = Color3.fromRGB(150, 92, 56)
-- The engine lights neon to about twice its colour: written dark, or it burns out to white.
local SIGNS = Color3.fromRGB(16, 140, 132)

local block, glow = BlockKit.block, BlockKit.glow

local Carved: PlotLook.Look = table.freeze({
	From = 4,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 2.1, Thick = 1.3, Tall = 4.2, Color = SHADE }),
			Kit.rail({ Up = 2.7, Thick = 1.4, Tall = 0.45, Color = SIGNS, Glows = true }),
			Kit.rail({ Up = 4.5, Thick = 1.8, Tall = 0.8, Color = BONE }),
			Kit.posts("odd", function()
				return {
					block("Totem", Vector3.new(2, 8.4, 2), Vector3.new(0, 4.2, 0), BONE),
					block("TotemBand", Vector3.new(2.2, 1, 2.2), Vector3.new(0, 6.6, 0), CLAY),
					block("TotemHead", Vector3.new(2.8, 2.6, 2.8), Vector3.new(0, 9.7, 0), SHADE),
					glow(
						block("TotemEyes", Vector3.new(3, 0.6, 1.9), Vector3.new(0, 10, 0), SIGNS)
					),
				}
			end),
			Kit.edge(CLAY),
			Kit.lamps(CLAY, SIGNS),
			Kit.both({
				block("TuskBand", Vector3.new(3.9, 1, 3.9), Vector3.new(18.9, 3.6, 0.5), CLAY),
				glow(block("TuskSign", Vector3.new(4, 0.4, 4), Vector3.new(18.9, 3.6, 0.5), SIGNS)),
			}),
		}),
		{},
		{
			Kit.piece("HornedSkull", Vector3.new(0, 5, 72), 0.6, 180),
			Kit.piece("Ammonite", Vector3.new(0, 14.8, 1.2), 0.42, 90),
		}
	),
	Token = Kit.set({}, {}, { Kit.piece("HornedSkull", Vector3.new(0, 0, 1), 0.1, 180) }),
})

return Carved
