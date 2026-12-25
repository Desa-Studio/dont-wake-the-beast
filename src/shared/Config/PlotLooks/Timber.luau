--!strict
-- PlotLooks/Timber: the pen after the first rebirth: new wood, two masts at the back with the pennants of the
-- plot between them, and a horned shield over the gate.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local BlockKit = require(script.Parent.Parent.BlockKit)
local Kit = require(script.Parent.Kit)

local HONEY = Color3.fromRGB(222, 162, 88)
local DARK = Color3.fromRGB(128, 80, 44)
local BONE = Color3.fromRGB(243, 230, 196)

local block, turned = BlockKit.block, BlockKit.turned

-- The horns of the shield, from the middle of its foot.
local HORNS = Kit.both({
	turned(block("Horn", Vector3.new(3.4, 1.5, 1.5), Vector3.new(3.4, 3.1, 0), BONE), 0, 0, 32),
	turned(block("HornTip", Vector3.new(2.8, 1, 1), Vector3.new(5, 4.9, 0), BONE), 0, 0, 68),
})
local SHIELD = block("Shield", Vector3.new(5.4, 4.2, 1.2), Vector3.new(0, 2.1, 0), DARK)
local FACE = block("ShieldFace", Vector3.new(3.8, 2.6, 1.6), Vector3.new(0, 2.1, 0), HONEY)

local Timber: PlotLook.Look = table.freeze({
	From = 1,
	Pen = Kit.pen("PenTimber", "PenTimberTint"),
	Token = Kit.set(Kit.scaled(Kit.join({ { SHIELD, FACE }, HORNS }), 0.55), {}),
})

return Timber
