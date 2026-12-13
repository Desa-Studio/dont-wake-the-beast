--!strict
-- Mutations: how often a beast spawns with each mutation and how much it multiplies its coins
-- (spec, "Bestias y mutaciones"; decision D67).
local Beast = require(script.Parent.Parent.Types.Beast)

export type MutationConfig = {
	-- The chance, from 0 to 1, that a beast spawns with this mutation.
	read Chance: number,
	-- What the coins the beast makes are multiplied by.
	read Coins: number,
}

local Mutations: { [Beast.Mutation]: MutationConfig } = {
	Golden = table.freeze({ Chance = 0.05, Coins = 2 }),
	Crystal = table.freeze({ Chance = 0.01, Coins = 4 }),
	Shadow = table.freeze({ Chance = 0.002, Coins = 8 }),
}
table.freeze(Mutations)

return Mutations
