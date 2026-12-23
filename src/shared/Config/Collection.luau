--!strict
-- Collection: the coins each biome pays, once in a lifetime, to whoever delivered its four species
-- that are not Legendary (decision D95). docs/balance.md says when the simulated player collects
-- each one and how much of that rebirth it pays: 25 % the first, under 5 % the others.

export type CollectionConfig = {
	-- By biome, in whole coins.
	read Rewards: { [string]: number },
}

local REWARDS: { [string]: number } = {
	Meadow = 5000,
	Swamp = 40000,
	Canyon = 400000,
	Frost = 2000000,
	Volcano = 10000000,
}
table.freeze(REWARDS)

local Collection: CollectionConfig = table.freeze({ Rewards = REWARDS })

return Collection
