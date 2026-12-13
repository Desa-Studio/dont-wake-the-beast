--!strict
-- A profile as version 3 of the game saves it: the profile of ProfileV2 with Speed trained, one
-- rebirth done and an Energy Drink that ends at a Unix time (decision D74).
-- ProfileRules.migrate has to keep reading this shape for as long as a player may still have it;
-- the version that replaces it adds its own fixture and leaves this one as it is.

-- Reason: saved data is plain tables, whatever the Profile type says today.
type Saved = { [string]: any }

-- Returns a new copy on every call, because a migration changes the table it is given.
return function(): Saved
	return {
		version = 3,
		createdAt = 1765497600,
		beasts = {
			{ species = "meadow_common" },
			{ species = "meadow_common", mutation = "Golden" },
		},
		coins = 250,
		uncollected = 37.5,
		settledAt = 1765501200,
		upgrades = { Pen = 1, Feeder = 2, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		speed = 1234.5,
		rebirths = 1,
		drinkUntil = 1765501500,
	}
end
