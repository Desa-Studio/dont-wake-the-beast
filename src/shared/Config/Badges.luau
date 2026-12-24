--!strict
-- Badges: the id Roblox gave to each badge of the game (docs/insignias.md has their names, texts and
-- pictures). One of 0 does not exist yet and nobody gets it; whoever earned it by then gets it the next
-- time they enter, save for `GiantCalmed`, which leaves no trace in the profile.

export type BadgesConfig = {
	-- One per Types/Badge.BadgeName.
	read Ids: { [string]: number },
	-- How many times a badge is asked for when Roblox fails, and the seconds between them.
	read Attempts: number,
	read RetrySeconds: number,
}

local IDS: { [string]: number } = {
	FirstBeast = 0,
	FirstRebirth = 0,
	FullPen = 0,
	OpenSwamp = 0,
	OpenCanyon = 0,
	OpenFrost = 0,
	OpenVolcano = 0,
	FirstCrystal = 0,
	FirstShadow = 0,
	FirstLegendary = 0,
	GiantCalmed = 0,
	AllBeasts = 0,
}
table.freeze(IDS)

local Badges: BadgesConfig = table.freeze({ Ids = IDS, Attempts = 3, RetrySeconds = 10 })

return Badges
