--!strict
-- Night: when the night falls on every server at once, how long each moment of it lasts and what some
-- of them bring (spec 007, J1). Rules/NightRules reads it against the clock of the servers.

export type NightConfig = {
	-- A night starts at every multiple of this, in seconds of the Unix clock: at :00, :05, :10…
	read EverySeconds: number,
	-- How long no bar falls by itself, and how long it is in a Long Nap.
	read LastsSeconds: number,
	read LongSeconds: number,
	-- The warning before it, the dark that sweeps the map, inside the night, and the dawn, after it.
	read WarnSeconds: number,
	read FallSeconds: number,
	read DawnSeconds: number,
	-- How long one place takes to turn once the edge of the dark, or of the light of the dawn, gets to it: it
	-- crosses the map in the rest of the fall.
	read TurnSeconds: number,
	-- One of every so many nights in a row is a Golden Moon, any of them: with 2, never three alike in a row.
	read GoldenEvery: number,
	-- The share of the nights that are a Long Nap; the others are normal.
	read LongChance: number,
	-- What a Golden Moon multiplies the chance of each mutation by, until the next night.
	read GoldenFactor: number,
	-- How many of the beasts asleep in each biome, in their order, turn Golden as it falls. Fewer where the players of
	-- many rebirths hunt, who would bring home little else.
	read MoonTurns: { number },
	-- A Legendary comes with the dawn of a night, this many nights after the last one, in turns.
	read LegendaryEvery: { number },
	-- A stray comes with the dawn of one of every so many nights. Config/Wonders.Star counts the same ones.
	read StrayEvery: number,
	-- Where the stray of each biome sleeps, as shares of its strip's length from the plaza: at its end.
	read StrayFrom: number,
	read StrayTo: number,
	-- For how long before a night the clock says what is coming.
	read AnnounceSeconds: number,
	-- How long the banner tells each piece of news of a night.
	read NewsSeconds: number,
	-- How long before the night a trial jumps to.
	read TrialLeadSeconds: number,
}

local Night: NightConfig = table.freeze({
	EverySeconds = 300,
	LastsSeconds = 20,
	LongSeconds = 40,
	WarnSeconds = 15,
	FallSeconds = 3,
	DawnSeconds = 3,
	TurnSeconds = 1,
	GoldenEvery = 2,
	LongChance = 0.2,
	GoldenFactor = 3,
	MoonTurns = table.freeze({ 3, 2, 1, 1, 1 }),
	LegendaryEvery = table.freeze({ 2, 3 }),
	StrayEvery = 2,
	StrayFrom = 0.9,
	StrayTo = 0.98,
	AnnounceSeconds = 60,
	NewsSeconds = 4,
	TrialLeadSeconds = 30,
})

return Night
