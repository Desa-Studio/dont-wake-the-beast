--!strict
-- BiomePrices: the coins that open each biome after the first (decision D78). Starting values,
-- set so the simulated player opens Swamp after the first rebirth and Canyon after the third.

local BiomePrices: { [string]: number } = { Swamp = 40000, Canyon = 750000 }
table.freeze(BiomePrices)

return BiomePrices
