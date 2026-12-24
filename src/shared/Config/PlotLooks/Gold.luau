--!strict
-- PlotLooks/Gold: the pen from the ninth rebirth: gold from the fence to the tips of the tusks, a horned
-- skull of gold over the gate and the open wings of a giant behind.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local GOLD = Color3.fromRGB(255, 196, 46)
local DEEP = Color3.fromRGB(196, 128, 22)
local FIRE = Color3.fromRGB(200, 84, 14)

local block, glow, turned = BlockKit.block, BlockKit.glow, BlockKit.turned

local Gold: PlotLook.Look = table.freeze({
	From = 9,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 1.5, Thick = 1.3, Tall = 1.3, Color = GOLD }),
			Kit.rail({ Up = 3.5, Thick = 1.3, Tall = 1.3, Color = GOLD }),
			Kit.rail({ Up = 2.5, Thick = 0.6, Tall = 0.7, Color = FIRE, Glows = true }),
			Kit.posts("all", function()
				return { block("Post", Vector3.new(1.8, 6.6, 1.8), Vector3.new(0, 3.3, 0), DEEP) }
			end),
			Kit.posts("odd", function()
				return {
					block("PostCap", Vector3.new(2.4, 0.9, 2.4), Vector3.new(0, 7, 0), GOLD),
					turned(
						glow(
							block("Ember", Vector3.new(1.5, 1.8, 1.5), Vector3.new(0, 8.4, 0), FIRE)
						),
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
				block("TuskRing", Vector3.new(3.7, 1, 3.7), Vector3.new(18.3, 8.6, 0.5), GOLD),
				block("TuskTip", Vector3.new(3.4, 2.2, 2.2), Vector3.new(8.7, 16.9, 0.5), GOLD),
			}),
		}),
		{},
		{
			Kit.piece("PterosaurWings", Vector3.new(0, 2, 57), 0.42, 0, { Tint = GOLD }),
			Kit.piece("HornedSkull", Vector3.new(0, 14.8, 2), 0.22, 180, { Tint = GOLD }),
		}
	),
	Token = Kit.set({}, {}, { Kit.piece("PterosaurWings", Vector3.zero, 0.07, 0) }),
})

return Gold
