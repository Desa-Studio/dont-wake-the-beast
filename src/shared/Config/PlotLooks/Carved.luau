--!strict
-- PlotLooks/Carved: the pen from the fourth rebirth: walls of carved bone with signs that glow, totems along
-- them, a fossil over the gate and a giant with three horns that watches from the slope.
local PlotLook = require(script.Parent.Parent.Parent.Types.PlotLook)
local Kit = require(script.Parent.Kit)

local Carved: PlotLook.Look = table.freeze({
	From = 4,
	Pen = Kit.pen("PenCarved"),
	Token = Kit.set({}, { Kit.piece("Ammonite", Vector3.new(0, 0, 0.3), 0.16, 90) }),
})

return Carved
