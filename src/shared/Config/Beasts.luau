--!strict
-- Beasts: the species catalog. Every number here is data, not code; Config/Validate checks it
-- before the server starts.
local Beast = require(script.Parent.Parent.Types.Beast)

-- Starting balance of Meadow (decision D54): the trip check of sprint 2 tunes these numbers. The
-- rarer a species, the more it weighs, the faster its bar drains, the more it hurts the cage and
-- the more coins it gives. docs/balance.md shows what each one gives a new player.
local Beasts: { Beast.Species } = {
	table.freeze({
		id = "meadow_common",
		name = "Meadow Snoozer",
		biome = "Meadow",
		rarity = "Common" :: Beast.Rarity,
		weight = 8,
		sleepDrain = 1.8,
		cageDamage = 5,
		coinsPerSecond = 1,
	}),
	table.freeze({
		id = "meadow_uncommon",
		name = "Dandy Dozer",
		biome = "Meadow",
		rarity = "Uncommon" :: Beast.Rarity,
		weight = 20,
		sleepDrain = 2.2,
		cageDamage = 8,
		coinsPerSecond = 3,
	}),
	table.freeze({
		id = "meadow_rare",
		name = "Snorehorn",
		biome = "Meadow",
		rarity = "Rare" :: Beast.Rarity,
		weight = 35,
		sleepDrain = 2.4,
		cageDamage = 12,
		coinsPerSecond = 8,
	}),
	table.freeze({
		id = "meadow_epic",
		name = "Thundernap",
		biome = "Meadow",
		rarity = "Epic" :: Beast.Rarity,
		weight = 70,
		sleepDrain = 3,
		cageDamage = 18,
		coinsPerSecond = 20,
	}),
}
table.freeze(Beasts)

return Beasts
