--!strict
-- Giant: what the server tells each client of the giant that wakes up (spec 007, G1).

export type Ending = "Calmed" | "Sneezed"

-- The calm it has as a function of time: `value` seconds at `at`, and one more per second and helper.
export type Bar = { read value: number, read at: number, read rate: number }

-- State key `giant`, while one wakes up and until its ending is over. Every instant is server time.
export type GiantView = {
	-- Its name in Config/Giant.Places.
	read name: string,
	read stirsAt: number,
	read wakesAt: number,
	read endsAt: number,
	read goal: number,
	read bar: Bar,
	-- Whether this player calms it now, and for how long they did up to `bar.at`.
	read calming: boolean,
	read helped: number,
	-- How it ended and when, and the coins this player got.
	read ending: Ending?,
	read endedAt: number?,
	read paid: number?,
}

-- What the service of the giants offers its peers.
export type GiantApi = {
	-- The name of the giant that wakes up now, until its ending is over, or nil.
	read current: () -> string?,
	-- Begins to wake up `name` now, or the one whose turn it is, and returns its name; nil while one
	-- does already, for a name no giant has and on a server without players. Only for DevTools.
	read wakeNow: (name: string?) -> string?,
}

return {}
