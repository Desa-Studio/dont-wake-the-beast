--!strict
-- TreadmillModels: the model of the treadmill of each level, from 0 to 10 (spec 005). A level that is
-- not here is drawn with blocks. Written by `py treadgen/luau.py`.
local TreadmillModel = require(script.Parent.Parent.Types.TreadmillModel)
local Level0 = require(script.Level0)
local Level1 = require(script.Level1)
local Level2 = require(script.Level2)
local Level3 = require(script.Level3)

local TreadmillModels: { [number]: TreadmillModel.TreadmillModel } = {
	[0] = Level0,
	[1] = Level1,
	[2] = Level2,
	[3] = Level3,
}
table.freeze(TreadmillModels)

return TreadmillModels
