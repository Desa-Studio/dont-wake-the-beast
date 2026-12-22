--!strict
-- Sizes: how often a beast spawns with each size and what that size does to its weight and to its
-- coins (decision D96). A beast without a size is normal: it takes the chance that is left and
-- multiplies nothing. How big each one is drawn is in Config/CreatureView.
local Beast = require(script.Parent.Parent.Types.Beast)

export type SizeConfig = {
	-- The chance, from 0 to 1, that a beast spawns with this size.
	read Chance: number,
	-- What the weight of its species is multiplied by.
	read Weight: number,
	-- What the coins it makes are multiplied by.
	read Coins: number,
}

local Sizes: { [Beast.Size]: SizeConfig } = {
	Small = table.freeze({ Chance = 0.15, Weight = 0.8, Coins = 0.8 }),
	Large = table.freeze({ Chance = 0.1, Weight = 1.25, Coins = 1.5 }),
}
table.freeze(Sizes)

return Sizes
