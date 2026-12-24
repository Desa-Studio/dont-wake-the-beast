--!strict
-- PlotLooks/Timber: the pen after the first rebirth: new wood, a mast at each back corner with the
-- pennants of the plot between them, and a horned shield over the gate.
local BlockTypes = require(script.Parent.Parent.Parent.Types.Block)
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local HONEY = Color3.fromRGB(222, 162, 88)
local DARK = Color3.fromRGB(128, 80, 44)
local BONE = Color3.fromRGB(243, 230, 196)
local IRON = Color3.fromRGB(58, 56, 72)
local LIGHT = Color3.fromRGB(214, 142, 46)

local block, turned = BlockKit.block, BlockKit.turned

-- The horns of the shield, from the middle of its foot.
local HORNS = Kit.both({
	turned(block("Horn", Vector3.new(3.4, 1.5, 1.5), Vector3.new(3.4, 3.1, 0), BONE), 0, 0, 32),
	turned(block("HornTip", Vector3.new(2.8, 1, 1), Vector3.new(5, 4.9, 0), BONE), 0, 0, 68),
})
local SHIELD = block("Shield", Vector3.new(5.4, 4.2, 1.2), Vector3.new(0, 2.1, 0), DARK)
local FACE = block("ShieldFace", Vector3.new(3.8, 2.6, 1.6), Vector3.new(0, 2.1, 0), HONEY)

local function onGate(blocks: { BlockTypes.Block }): { BlockTypes.Block }
	local moved = {}
	for _, one in blocks do
		table.insert(moved, Kit.moved(one, Vector3.new(0, 15, 0.5)))
	end
	return moved
end

-- The pennants hang from the yard between the masts, a long one and a short one in turn.
local PENNANTS = {}
for index, x in { -14, -7, 0, 7, 14 } do
	local long = if index % 2 == 1 then 5.5 else 3.8
	table.insert(
		PENNANTS,
		block("Pennant", Vector3.new(3.8, long, 0.4), Vector3.new(x, 17.4 - long / 2, 49.6), HONEY)
	)
end

local Timber: PlotLook.Look = table.freeze({
	From = 1,
	Pen = Kit.set(
		Kit.join({
			Kit.rail({ Up = 1.5, Thick = 1.2, Tall = 1.1, Color = HONEY }),
			Kit.rail({ Up = 3.5, Thick = 1.2, Tall = 1.1, Color = HONEY }),
			Kit.rail({ Up = 5.4, Thick = 1.5, Tall = 0.8, Color = DARK }),
			Kit.edge(HONEY),
			Kit.lamps(IRON, LIGHT),
			Kit.both({
				block("Mast", Vector3.new(1.5, 20, 1.5), Vector3.new(19.6, 10, 49.6), DARK),
				block("MastFoot", Vector3.new(2.6, 2, 2.6), Vector3.new(19.6, 1, 49.6), HONEY),
				block("MastTop", Vector3.new(2.2, 1.2, 2.2), Vector3.new(19.6, 20.4, 49.6), BONE),
			}),
			{ block("Yard", Vector3.new(43, 1.2, 1.2), Vector3.new(0, 17.8, 49.6), HONEY) },
			onGate({ SHIELD }),
			onGate(HORNS),
		}),
		Kit.join({ PENNANTS, onGate({ FACE }) }),
		{}
	),
	Token = Kit.set(Kit.join({ { SHIELD, FACE }, HORNS }), {}, {}),
})

return Timber
