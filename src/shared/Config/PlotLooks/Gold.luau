--!strict
-- PlotLooks/Gold: the pen from the ninth rebirth: gold from the fence to the tips of the tusks, a horned
-- skull of gold over the gate and the open wings of a giant behind.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local GOLD = Color3.fromRGB(255, 196, 46)
local DEEP = Color3.fromRGB(196, 128, 22)
local FIRE = Color3.fromRGB(200, 84, 14)
local WINE = Color3.fromRGB(150, 40, 30)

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

-- The wings, open, from the middle between their feet: two long fingers of each and what hangs from them.
local WINGS = Kit.join({
	{ block("WingBack", Vector3.new(5, 5, 4), Vector3.new(0, 25, 0), DEEP) },
	Kit.both({
		turned(block("Finger", Vector3.new(2.4, 14, 2.4), Vector3.new(20.4, 7, 0), GOLD), 0, 0, -3),
		turned(
			block("FingerTop", Vector3.new(2.2, 14, 2.2), Vector3.new(19.4, 20, 0), GOLD),
			0,
			0,
			12
		),
		block("WingKnot", Vector3.new(4, 4, 4), Vector3.new(17.6, 27.4, 0), DEEP),
		turned(block("Arm", Vector3.new(10.4, 2.2, 2.2), Vector3.new(13, 24, 0), GOLD), 0, 0, 34),
		turned(block("ArmIn", Vector3.new(9, 2, 2), Vector3.new(5, 23.4, 0), GOLD), 0, 0, -28),
		turned(block("Claw", Vector3.new(5, 1.1, 1.1), Vector3.new(20.4, 30.6, 0), GOLD), 0, 0, 44),
		turned(
			block("Claw", Vector3.new(4.6, 1.1, 1.1), Vector3.new(16.8, 31.6, 0), GOLD),
			0,
			0,
			96
		),
		block("Skin", Vector3.new(5.6, 15, 0.7), Vector3.new(16.6, 17, 0), WINE),
		block("Skin", Vector3.new(4.4, 7, 0.7), Vector3.new(11.6, 18.6, 0), WINE),
		block("Skin", Vector3.new(4.4, 4, 0.7), Vector3.new(7.2, 20.4, 0), WINE),
	}),
})

local Gold: PlotLook.Look = table.freeze({
	From = 9,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 1.5, Thick = 1.3, Tall = 1.3, Color = GOLD }),
			Kit.rail({ Up = 3.5, Thick = 1.3, Tall = 1.3, Color = GOLD }),
			Kit.rail({ Up = 2.5, Thick = 0.6, Tall = 0.7, Color = FIRE, Glows = true }),
			Kit.posts("odd", function()
				return { block("Post", Vector3.new(2, 7.2, 2), Vector3.new(0, 3.6, 0), DEEP) }
			end),
			Kit.sidePosts("odd", function()
				return {
					turned(
						glow(block("Ember", Vector3.new(1.6, 2, 1.6), Vector3.new(0, 8.2, 0), FIRE)),
						0,
						45,
						0
					),
				}
			end),
			Kit.edge(GOLD),
			Kit.lamps(GOLD, FIRE),
			Kit.both({
				block("TuskFoot", Vector3.new(4, 1.4, 4), Vector3.new(18.7, 0.7, 0.5), GOLD),
				block("TuskRing", Vector3.new(3.9, 1, 3.9), Vector3.new(19, 4.4, 0.5), GOLD),
				block("TuskTip", Vector3.new(3.4, 2.2, 2.2), Vector3.new(8.7, 16.9, 0.5), GOLD),
			}),
			Kit.onGate(SKULL),
			Kit.shifted(WINGS, Vector3.new(0, 3, 56)),
		}),
		{},
		{}
	),
	Token = Kit.set(Kit.scaled(SKULL, 0.45), {}, {}),
})

return Gold
