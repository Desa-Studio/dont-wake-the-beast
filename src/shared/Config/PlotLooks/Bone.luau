--!strict
-- PlotLooks/Bone: the pen from the second rebirth: a fence of bone, a rib cage as tall as a tree behind it and
-- the skull of a mammoth over the gate.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local BONE = Color3.fromRGB(243, 230, 196)
local SHADE = Color3.fromRGB(205, 184, 140)
local IVORY = Color3.fromRGB(255, 246, 220)
local DARK = Color3.fromRGB(58, 44, 40)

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

local Bone: PlotLook.Look = table.freeze({
	From = 2,
	Pen = Kit.pen("PenBone"),
	Token = Kit.set(Kit.scaled(SKULL, 0.45), {}),
})

return Bone
