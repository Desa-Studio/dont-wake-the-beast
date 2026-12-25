--!strict
-- A profile as version 9 of the game saves it: the profile of ProfileV8 with some of the goals past the list
-- done (spec 009).
-- ProfileRules.migrate has to keep reading this shape for as long as a
-- player may still have it; the version that replaces it adds its own fixture and leaves this one
-- as it is.

-- Reason: saved data is plain tables, whatever the Profile type says today.
type Saved = { [string]: any }

-- Returns a new copy on every call, because a migration changes the table it is given.
return function(): Saved
	return {
		version = 9,
		createdAt = 1765497600,
		beasts = {
			{ species = "meadow_common" },
			{ species = "meadow_common", mutation = "Golden" },
			{ species = "swamp_rare", size = "Large" },
		},
		coins = 250,
		uncollected = 37.5,
		settledAt = 1765501200,
		upgrades = { Pen = 1, Feeder = 2, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		speed = 1234.5,
		rebirths = 1,
		drinkUntil = 1765501500,
		biomes = { "Swamp" },
		cartBroken = true,
		speedStep = 1,
		secondChances = 1,
		tutorialStep = 6,
		purchaseIds = { "receipt-1", "receipt-2" },
		collection = {
			meadow_common = { Normal = true, Golden = true },
			meadow_epic = { Shadow = true },
			swamp_rare = { Normal = true },
		},
		collectionClaimed = { Meadow = true },
		goalsDone = 3,
		codes = { "WELCOME" },
		referrals = 2,
		wasReferred = true,
		companion = "meadow_common:Golden",
		collectionDue = {
			meadow_epic = { Shadow = true },
			swamp_rare = { Normal = true },
		},
		goalTally = { big = { rebirth3 = true }, giant = true, errands = 7, count = 2 },
		settings = { sound = true, music = false, effects = "Low" },
	}
end
