--!strict
-- TreadmillModels: the model of the treadmill of each level, from 0 to 10 (spec 005). A level that is
-- not here is drawn with blocks. Written by `py treadgen/luau.py`.
local TreadmillModel = require(script.Parent.Parent.Types.TreadmillModel)
local Level0 = require(script.Level0)
local Level1 = require(script.Level1)
local Level2 = require(script.Level2)
local Level3 = require(script.Level3)
local Level4 = require(script.Level4)
local Level5 = require(script.Level5)
local Level6 = require(script.Level6)
local Level7 = require(script.Level7)
local Level8 = require(script.Level8)
local Level9 = require(script.Level9)
local Level10 = require(script.Level10)

local TreadmillModels: { [number]: TreadmillModel.TreadmillModel } = {
	[0] = Level0,
	[1] = Level1,
	[2] = Level2,
	[3] = Level3,
	[4] = Level4,
	[5] = Level5,
	[6] = Level6,
	[7] = Level7,
	[8] = Level8,
	[9] = Level9,
	[10] = Level10,
}
table.freeze(TreadmillModels)

return TreadmillModels
