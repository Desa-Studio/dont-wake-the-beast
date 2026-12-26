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
	-- The share of the nights that are a Golden Moon and a Long Nap; the others are normal.
	read GoldenChance: number,
	read LongChance: number,
	-- What a Golden Moon multiplies the chance of each mutation by, until the next night: also the share of those
	-- asleep already that turn Golden as it falls (Rules/HourTurnRules).
	read GoldenFactor: number,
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
	GoldenChance = 0.5,
	LongChance = 0.2,
	GoldenFactor = 3,
	LegendaryEvery = table.freeze({ 2, 3 }),
	StrayEvery = 2,
	StrayFrom = 0.9,
	StrayTo = 0.98,
	AnnounceSeconds = 60,
	NewsSeconds = 4,
	TrialLeadSeconds = 30,
})

return Night
