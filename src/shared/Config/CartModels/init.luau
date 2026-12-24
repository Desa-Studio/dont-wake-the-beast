--!strict
-- CartModels: the model of each cart, by its number in Config/Carts (spec 005). A cart that is not here is
-- drawn with blocks. Written by `py -m cartgen luau`.
local CartModel = require(script.Parent.Parent.Types.CartModel)

local CartModels: { [number]: CartModel.CartModel } = {}
table.freeze(CartModels)

return CartModels
