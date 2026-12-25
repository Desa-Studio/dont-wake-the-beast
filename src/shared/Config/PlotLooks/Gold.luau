--!strict
-- PlotLooks/Gold: the pen from the ninth rebirth: gold from the fence to the tips of the horns of its skull, and
-- the open wings of a giant behind.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local GOLD = Color3.fromRGB(255, 196, 46)
local DEEP = Color3.fromRGB(196, 128, 22)
local FIRE = Color3.fromRGB(200, 84, 14)

local block, glow, turned = BlockKit.block, BlockKit.glow, BlockKit.turned

-- The golden skull over the gate, from the middle of its foot.
local SKULL = Kit.join({
	{
		block("Skull", Vector3.new(6, 5, 4.6), Vector3.new(0, 3.6, 0), GOLD),
		block("SkullSnout", Vector3.new(4, 3, 3.4), Vector3.new(0, 1.7, -3.2), DEEP),
	},
	Kit.both({
		glow(block("SkullEye", Vector3.new(1.4, 1.2, 0.6), Vector3.new(1.7, 4.4, -2.2), FIRE)),
		turned(
			block("SkullHorn", Vector3.new(4, 1.7, 1.7), Vector3.new(4.2, 6, 0), DEEP),
			0,
			0,
			38
		),
		turned(
			block("SkullTip", Vector3.new(3.4, 1.1, 1.1), Vector3.new(6, 8.6, 0), GOLD),
			0,
			0,
			72
		),
	}),
})

local Gold: PlotLook.Look = table.freeze({
	From = 9,
	Pen = Kit.pen("PenGold"),
	Token = Kit.set(Kit.scaled(SKULL, 0.45), {}),
})

return Gold
