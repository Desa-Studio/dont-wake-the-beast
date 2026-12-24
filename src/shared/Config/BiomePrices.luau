--!strict
-- BiomePrices: the coins that open each biome after the first (decision D78). Starting values,
-- set so the simulated player opens Swamp after the first rebirth, Canyon after the third, Frost after
-- the fifth and Volcano after the seventh (decision D52 of spec 003). Frost asks for clearly more than the
-- fifth rebirth does: with 5,000,000 some players bought it before that one (decision J3-D16 of spec 007).

local BiomePrices: { [string]: number } =
	{ Swamp = 40000, Canyon = 750000, Frost = 5500000, Volcano = 32000000 }
table.freeze(BiomePrices)

return BiomePrices
