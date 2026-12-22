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
	-- Starting balance of Swamp (decision D81): each species weighs and gives more than the Epic of
	-- Meadow; inside Swamp, the rarer the more of each number, as in Meadow.
	table.freeze({
		id = "swamp_common",
		name = "Mudnapper",
		biome = "Swamp",
		rarity = "Common" :: Beast.Rarity,
		weight = 80,
		sleepDrain = 2,
		cageDamage = 8,
		coinsPerSecond = 35,
	}),
	table.freeze({
		id = "swamp_uncommon",
		name = "Bogsnore",
		biome = "Swamp",
		rarity = "Uncommon" :: Beast.Rarity,
		weight = 110,
		sleepDrain = 2.3,
		cageDamage = 11,
		coinsPerSecond = 60,
	}),
	table.freeze({
		id = "swamp_rare",
		name = "Mossy Mumbler",
		biome = "Swamp",
		rarity = "Rare" :: Beast.Rarity,
		weight = 150,
		sleepDrain = 2.6,
		cageDamage = 15,
		coinsPerSecond = 100,
	}),
	table.freeze({
		id = "swamp_epic",
		name = "Gloomgator",
		biome = "Swamp",
		rarity = "Epic" :: Beast.Rarity,
		weight = 220,
		sleepDrain = 3,
		cageDamage = 20,
		coinsPerSecond = 170,
	}),
	-- Starting balance of Canyon (decision D81): each species weighs and gives more than the Epic of
	-- Swamp; their bars drain slower than that of the Epic of Meadow, as they sleep much farther.
	table.freeze({
		id = "canyon_common",
		name = "Pebble Puff",
		biome = "Canyon",
		rarity = "Common" :: Beast.Rarity,
		weight = 300,
		sleepDrain = 1.6,
		cageDamage = 10,
		coinsPerSecond = 300,
	}),
	table.freeze({
		id = "canyon_uncommon",
		name = "Dusty Drowse",
		biome = "Canyon",
		rarity = "Uncommon" :: Beast.Rarity,
		weight = 400,
		sleepDrain = 1.8,
		cageDamage = 14,
		coinsPerSecond = 450,
	}),
	table.freeze({
		id = "canyon_rare",
		name = "Cliffsnorer",
		biome = "Canyon",
		rarity = "Rare" :: Beast.Rarity,
		weight = 550,
		sleepDrain = 2,
		cageDamage = 19,
		coinsPerSecond = 700,
	}),
	table.freeze({
		id = "canyon_epic",
		name = "Boulderdream",
		biome = "Canyon",
		rarity = "Epic" :: Beast.Rarity,
		weight = 800,
		sleepDrain = 2.2,
		cageDamage = 25,
		coinsPerSecond = 1100,
	}),
}
table.freeze(Beasts)

return Beasts
