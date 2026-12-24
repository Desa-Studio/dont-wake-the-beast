--!strict
-- Legendary: where a Legendary beast appears and which ones there are (decision D81); when, is in
-- Config/Night. One is alive
-- at a time, in a biome picked at random, somewhere between From and To of its strip.
local Beast = require(script.Parent.Parent.Types.Beast)

export type LegendaryConfig = {
	-- Where it sleeps, as shares of its strip's length from the plaza.
	read From: number,
	read To: number,
	-- How long the announcement stays on screen, and each step of its story.
	read AnnounceSeconds: number,
	read StorySeconds: number,
	-- How long it stays loose once it got away: longer than the others, for the whole server to come.
	read LooseSeconds: number,
	-- At most one per biome; Rules/BeastRegistry reads them after Config/Beasts.
	read Species: { Beast.Species },
}

-- Starting values (decision D81): each one is worth and weighs more than the Epic of its biome.
local SPECIES: { Beast.Species } = {
	table.freeze({
		id = "meadow_legendary",
		name = "Dawnmane",
		biome = "Meadow",
		rarity = "Legendary" :: Beast.Rarity,
		weight = 400,
		sleepDrain = 3.2,
		cageDamage = 25,
		coinsPerSecond = 250,
	}),
	table.freeze({
		id = "swamp_legendary",
		name = "Mire Monarch",
		biome = "Swamp",
		rarity = "Legendary" :: Beast.Rarity,
		weight = 600,
		sleepDrain = 3.1,
		cageDamage = 30,
		coinsPerSecond = 1500,
	}),
	table.freeze({
		id = "canyon_legendary",
		name = "Snoozelord",
		biome = "Canyon",
		rarity = "Legendary" :: Beast.Rarity,
		weight = 1500,
		sleepDrain = 2.3,
		cageDamage = 40,
		coinsPerSecond = 6000,
	}),
	table.freeze({
		id = "frost_legendary",
		name = "Aurora Slumberer",
		biome = "Frost",
		rarity = "Legendary" :: Beast.Rarity,
		weight = 4000,
		sleepDrain = 1.4,
		cageDamage = 48,
		coinsPerSecond = 19000,
	}),
	table.freeze({
		id = "volcano_legendary",
		name = "Eruption King",
		biome = "Volcano",
		rarity = "Legendary" :: Beast.Rarity,
		weight = 14000,
		sleepDrain = 1.1,
		cageDamage = 55,
		coinsPerSecond = 40000,
	}),
}
table.freeze(SPECIES)

local Legendary: LegendaryConfig = table.freeze({
	From = 0.85,
	To = 0.97,
	AnnounceSeconds = 6,
	StorySeconds = 4,
	LooseSeconds = 30,
	Species = SPECIES,
})

return Legendary
