--!strict
-- GoldenHour: the hour of every week in which every night is special, on every server at once (spec 012, AS).
-- Rules/GoldenHourRules reads it against the clock of the servers. It comes switched off (Config/Switches).

-- How the beasts that sleep already as it begins turn into mutated ones, one by one (Rules/HourTurnRules).
export type TurnsConfig = {
	-- How long after it begins the first one turns, and how often another does: each time in the next biome.
	read FirstSeconds: number,
	read EverySeconds: number,
	-- For how long after it begins any may.
	read ForSeconds: number,
	-- How far from every player it is: whoever is nearer may have picked that one. More than from where the fastest
	-- one may ask for it on the run (CaptureRules.askReach).
	read ClearStuds: number,
	-- How often another one turns back once a Golden Moon is over: every client draws each one again.
	read BackSeconds: number,
}

export type GoldenHourConfig = {
	-- When it begins: so long after the start of each week of the Unix clock, a Thursday at 00:00 UTC. It is a
	-- multiple of Night.EverySeconds, as is how long it lasts, so that it begins and ends as a night falls.
	read StartsAt: number,
	read LastsSeconds: number,
	-- What the chance of each mutation is multiplied by all through it: more than in a Golden Moon.
	read Factor: number,
	read Turns: TurnsConfig,
	-- For how long before it the plaza counts down to it.
	read TellSeconds: number,
	-- Where its sign is in the plaza, on the ground.
	read Sign: Vector2,
	-- How long the banner tells each piece of news of it.
	read NewsSeconds: number,
}

local HOUR, DAY = 3600, 86400

local GoldenHour: GoldenHourConfig = table.freeze({
	-- Saturday at 19:00 UTC: 14:00 in New York and Bogotá, 16:00 in São Paulo, 19:00 in London, 20:00 in Madrid.
	StartsAt = 2 * DAY + 19 * HOUR,
	LastsSeconds = HOUR,
	Factor = 5,
	Turns = table.freeze({
		FirstSeconds = 4,
		EverySeconds = 2,
		ForSeconds = 60,
		ClearStuds = 50,
		BackSeconds = 0.2,
	}),
	TellSeconds = DAY,
	Sign = Vector2.new(-26, -43),
	NewsSeconds = 5,
})

return GoldenHour
