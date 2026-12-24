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

return {}
