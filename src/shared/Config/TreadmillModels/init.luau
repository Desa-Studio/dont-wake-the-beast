--!strict
-- TreadmillModels: the model of the treadmill of each level, from 0 to 10 (spec 005). A level that is
-- not here is drawn with blocks. Written by `py treadgen/luau.py`.
local TreadmillModel = require(script.Parent.Parent.Types.TreadmillModel)
local Level0 = require(script.Level0)

local TreadmillModels: { [number]: TreadmillModel.TreadmillModel } = {
	[0] = Level0,
}
table.freeze(TreadmillModels)

return TreadmillModels
