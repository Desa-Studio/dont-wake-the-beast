--!strict
-- CartModels: the model of each cart, by its number in Config/Carts (spec 005). A cart that is not here is
-- drawn with blocks. Written by `py -m cartgen luau`.
local CartModel = require(script.Parent.Parent.Types.CartModel)
local BeastBarge = require(script.BeastBarge)
local FarmCart = require(script.FarmCart)
local IronHauler = require(script.IronHauler)
local NeonCruiser = require(script.NeonCruiser)
local RicketyWagon = require(script.RicketyWagon)

local CartModels: { [number]: CartModel.CartModel } = {
	[1] = RicketyWagon,
	[2] = FarmCart,
	[3] = IronHauler,
	[4] = NeonCruiser,
	[5] = BeastBarge,
}
table.freeze(CartModels)

return CartModels
