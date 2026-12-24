--!strict
-- PlotLooks/Bone: the pen from the second rebirth: the fence is bone, ribs close over its sides, the
-- ribs of a mammoth stand behind it and its skull looks out over the gate.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local BONE = Color3.fromRGB(243, 230, 196)
local SHADE = Color3.fromRGB(205, 184, 140)
local IRON = Color3.fromRGB(58, 56, 72)
local LIGHT = Color3.fromRGB(214, 142, 46)

local block, turned = BlockKit.block, BlockKit.turned

local Bone: PlotLook.Look = table.freeze({
	From = 2,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 1.5, Thick = 1.2, Tall = 1.1, Color = BONE }),
			Kit.rail({ Up = 3.5, Thick = 1.2, Tall = 1.1, Color = BONE }),
			Kit.posts("all", function()
				return {
					block("Knuckle", Vector3.new(1.6, 5.2, 1.6), Vector3.new(0, 2.6, 0), SHADE),
				}
			end),
			Kit.posts("odd", function()
				return {
					turned(
						block("Rib", Vector3.new(1.3, 5.6, 1.3), Vector3.new(0.5, 8.2, 0), BONE),
						0,
						0,
						-12
					),
					turned(
						block("RibTip", Vector3.new(1, 4.6, 1), Vector3.new(0.1, 12.6, 0), BONE),
						0,
						0,
						24
					),
				}
			end),
			Kit.edge(SHADE),
			Kit.lamps(IRON, LIGHT),
		}),
		{},
		{
			Kit.piece("MammothRibs", Vector3.new(0, 3, 56), 0.8, 0),
			Kit.piece("MammothSkull", Vector3.new(0, 14.6, 1.5), 0.2, 180),
		}
	),
	Token = Kit.set({}, {}, { Kit.piece("MammothSkull", Vector3.zero, 0.1, 180) }),
})

return Bone
