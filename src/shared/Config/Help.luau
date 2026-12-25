--!strict
-- Help: calming the beast of another player (spec 009, B): from how far it shows that they need it, how far
-- they may walk meanwhile and what it pays.

export type HelpConfig = {
	-- From how many studs a player sees that the beast of another one is about to wake up.
	read SeeStuds: number,
	-- Help is asked for within Config/Trip.CalmDistance, and begins once who helps stands and goes on while they
	-- are this near: who carries the beast runs home, and needs a moment to stop.
	read KeepStuds: number,
	-- And as far as who carries it runs in KeepSeconds, for who is faster.
	read KeepSeconds: number,
	-- Only the nearest one shows it, until another one is SwapStuds nearer.
	read SwapStuds: number,
	-- Who begins to help the same player and cuts it short CutsAllowed times in CutsSeconds waits PauseSeconds
	-- before they may begin again with that one.
	-- One they step out of because the other one ran more than RanStuds meanwhile is not cut short.
	read CutsAllowed: number,
	read CutsSeconds: number,
	read PauseSeconds: number,
	read RanStuds: number,
	-- The screen of who helps shows the others where they were a moment ago: help is asked for as far as who
	-- carries the beast runs in LagSeconds past Config/Trip.CalmDistance.
	read LagSeconds: number,
	-- Calming the beast of another player takes no charge once in FreeSeconds.
	read FreeSeconds: number,
	-- A beast saved at the last moment is news for the whole server: once in NewsSeconds, and the same two
	-- players once in NewsAgainSeconds.
	read NewsSeconds: number,
	read NewsAgainSeconds: number,
	-- Calming a restless beast pays what the pen of who helps makes in RewardSeconds, and no less than
	-- RewardMin.
	read RewardSeconds: number,
	read RewardMin: number,
	-- The same player pays once in SamePersonSeconds, and all of them MostInWindow times in WindowSeconds.
	read SamePersonSeconds: number,
	read WindowSeconds: number,
	read MostInWindow: number,
}

local Help: HelpConfig = table.freeze({
	SeeStuds = 150,
	KeepStuds = 20,
	KeepSeconds = 2.5,
	LagSeconds = 0.75,
	SwapStuds = 5,
	CutsAllowed = 3,
	CutsSeconds = 30,
	PauseSeconds = 30,
	RanStuds = 4,
	FreeSeconds = 60,
	NewsSeconds = 60,
	NewsAgainSeconds = 600,
	RewardSeconds = 10,
	RewardMin = 20,
	SamePersonSeconds = 300,
	WindowSeconds = 600,
	MostInWindow = 3,
})

return Help
