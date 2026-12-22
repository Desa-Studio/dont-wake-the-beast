--!strict
-- Collection: the coins each biome pays, once in a lifetime, to whoever delivered its four species
-- that are not Legendary (decision D95). Starting values: 25, 8 and 10 % of the rebirth during
-- which a player completes each biome.

export type CollectionConfig = {
	-- By biome, in whole coins.
	read Rewards: { [string]: number },
}

local REWARDS: { [string]: number } = { Meadow = 5000, Swamp = 40000, Canyon = 400000 }
table.freeze(REWARDS)

local Collection: CollectionConfig = table.freeze({ Rewards = REWARDS })

return Collection
