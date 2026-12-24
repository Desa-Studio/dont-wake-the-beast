--!strict
-- PlotLooks/Bone: the pen from the second rebirth: the fence is bone, ribs close over its sides, a rib
-- cage as tall as a tree stands behind it and the skull of a mammoth looks out over the gate.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local BONE = Color3.fromRGB(243, 230, 196)
local SHADE = Color3.fromRGB(205, 184, 140)
local IVORY = Color3.fromRGB(255, 246, 220)
local DARK = Color3.fromRGB(58, 44, 40)
local IRON = Color3.fromRGB(58, 56, 72)
local LIGHT = Color3.fromRGB(214, 142, 46)

local block, turned = BlockKit.block, BlockKit.turned

-- The skull, from the middle of its foot: it looks towards the plaza.
local SKULL = Kit.join({
	{
		block("Skull", Vector3.new(6, 5, 5), Vector3.new(0, 4.4, 0), BONE),
		block("SkullTop", Vector3.new(4.4, 1.6, 3.8), Vector3.new(0, 7.6, 0.2), BONE),
		block("SkullNose", Vector3.new(2, 1.8, 0.6), Vector3.new(0, 4.6, -2.5), DARK),
		block("SkullJaw", Vector3.new(4.4, 2.4, 3.4), Vector3.new(0, 1.2, -1), SHADE),
	},
	Kit.both({
		block("SkullEye", Vector3.new(0.6, 1.8, 1.8), Vector3.new(2.9, 5, -1.2), DARK),
		turned(
			block("Tusk", Vector3.new(1.3, 1.3, 4.6), Vector3.new(2.6, 1.6, -3.8), IVORY),
			0,
			-24,
			0
		),
		turned(
			block("TuskTip", Vector3.new(1, 1, 3.8), Vector3.new(3.3, 2.7, -6.6), IVORY),
			38,
			20,
			0
		),
	}),
})

-- One arch of the rib cage, `wide` studs from its middle to its feet and `high` tall, at the depth `z`.
local function arch(wide: number, high: number, z: number): { PlotLook.Block }
	local thick = 2.4
	return Kit.join({
		{
			block("Spine", Vector3.new(wide * 0.75, thick, thick), Vector3.new(0, high, z), BONE),
			block("SpineKnot", Vector3.new(3, 4, 3.4), Vector3.new(0, high + 1, z), SHADE),
		},
		Kit.both({
			turned(
				block(
					"RibLeg",
					Vector3.new(thick, high * 0.62, thick),
					Vector3.new(wide, high * 0.34, z),
					BONE
				),
				0,
				0,
				4
			),
			turned(
				block(
					"RibShoulder",
					Vector3.new(thick, high * 0.52, thick),
					Vector3.new(wide * 0.7, high * 0.82, z),
					BONE
				),
				0,
				0,
				48
			),
		}),
	})
end

local Bone: PlotLook.Look = table.freeze({
	From = 2,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 1.5, Thick = 1.2, Tall = 1.1, Color = BONE }),
			Kit.rail({ Up = 3.5, Thick = 1.2, Tall = 1.1, Color = BONE }),
			Kit.posts("odd", function()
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
			Kit.onGate(SKULL),
			arch(18, 27, 54),
			arch(14, 23, 61),
		}),
		{},
		{}
	),
	Token = Kit.set(Kit.scaled(SKULL, 0.45), {}, {}),
})

return Bone
