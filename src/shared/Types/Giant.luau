--!strict
-- Giant: what the server tells each client of the giant that wakes up, and what the service and the
-- controllers of the giants offer their peers (spec 007, G1).
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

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

-- What the service of the giants offers its peers. The session type comes as `S`, as in Types/Economy.
export type GiantApi<S> = {
	-- The name of the giant that wakes up now, until its ending is over, or nil.
	read current: () -> string?,
	-- Begins to wake up `name` now, or the one whose turn it is, and returns its name; nil while one
	-- does already, for a name no giant has and on a server without players. Only for DevTools.
	read wakeNow: (name: string?) -> string?,
	-- Fires for each player who helped enough to calm one, before the save of what it pays.
	read Calmed: Signal<S>,
}

-- What the giant that wakes up does at an instant. Stirring: it is about to wake up. Waking: the players
-- calm it. Ending: it sleeps again, or it sneezed.
export type Stage = "Stirring" | "Waking" | "Ending"

-- What a client knows of the giant and asks for; ClientContext wraps it.
export type GiantControlsApi = {
	-- The giant that wakes up, as the server last said, or nil.
	read view: () -> GiantView?,
	-- What it does now; nil without one.
	read stage: () -> Stage?,
	-- How much of the calm it needs it has now, from 0 to 1, and for how many seconds this player helped.
	read calmShare: () -> number,
	read helped: () -> number,
	-- How open its eye is now, from 0 to 1: more as its time runs out and less the calmer it is.
	read eyeOpen: () -> number,
	-- Whether the player is told to go: it is not over and from where they are they get there in time to calm it.
	-- Who was late once is not told again of that one, unless they get to it; who got to it is, until it is over.
	read calls: () -> boolean,
	-- Whether pressing Calm now calms it: it wakes up, the player is where they can and nothing of
	-- theirs, nor of a player beside them, is waiting for that press.
	read offers: () -> boolean,
	-- Whether this player calms it now.
	read calming: () -> boolean,
	-- Whether a press of Calm now is for it, and for nobody else: while the player calms it, all of them are.
	read takesPress: () -> boolean,
	-- Begins to calm it. It never stops it: walking is what lets go.
	read press: () -> (),
	-- Fires when the server says something new of it, and with nil once it is over.
	read Changed: Signal<GiantView?>,
	-- Fires with the code of a refusal worth telling.
	read Refused: Signal<string>,
}

return {}
