--!strict
-- PlotLooks/Crystal: the pen from the sixth rebirth: violet stone that crystals break out of, on every post,
-- over the gate and, as tall as trees, behind it.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local Kit = require(script.Parent.Kit)

local Crystal: PlotLook.Look = table.freeze({
	From = 6,
	Pen = Kit.pen("PenCrystal"),
	Token = Kit.set({}, { Kit.piece("IceCrystals", Vector3.zero, 0.25, 0) }),
})

return Crystal
