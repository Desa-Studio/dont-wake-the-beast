--!strict
-- TreadmillModels: the model of the treadmill of each level, from 0 to 10 (spec 005). A level that is
-- not here is drawn with blocks.
local TreadmillModel = require(script.Parent.Parent.Types.TreadmillModel)

local TreadmillModels: { [number]: TreadmillModel.TreadmillModel } = {}
table.freeze(TreadmillModels)

return TreadmillModels
