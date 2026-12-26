--!strict
-- Trip: the shared types of a trip on foot: hazards, the mood of a carried beast, its sleep bar,
-- the Calm and the load, and what the service of the trips offers its peers. Every instant in them
-- is server time (decision D53).
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

export type Hazard = "pothole" | "rock" | "ram" | "jump" | "guard"

-- What lies on the ground in the way of a player, who is told of each once (spec 011, AH).
export type Obstacle = "pothole" | "rock" | "mud"
-- All that a player is told of once, the first time they get into it: also the noise they make by running, which
-- wakes no beast but has it not let them take it (spec 014, DM).
export type Tip = Obstacle | "noise"

-- What is told of the mother that runs after who took her beast (spec 009, L): she woke up, for the first
-- time ever (`first`) or not, or she went
-- back to sleep without having caught them once, which pays.
export type GuardEvent = "first" | "woke" | "outran"

-- How a chase of hers ended: she caught them at least once, they got away clean and were paid, or she left for
-- another reason, such as the night or a beast they no longer have.
export type GuardEnd = "Caught" | "Outran" | "Gone"

-- What the service of the mothers offers its peers.
export type GuardsApi<S> = {
	-- Whether one runs after the player now, or is about to.
	read isAfter: (session: S) -> boolean,
	-- Whether the player looks back at one who gets up, and not at the way: their bumps do not count.
	read blinds: (session: S) -> boolean,
	-- Fires when a chase ends with its player still there: how, in which biome and whether she was their first.
	read Ended: Signal<S, GuardEnd, string, boolean>,
}

export type Mood = "Asleep" | "Restless" | "Awake"

-- The sleep bar of one carried beast as a function of time (SleepRules reads it).
-- `least` is what it does not go under, for who only sees it: nil for 0.
export type SleepState = {
	read value: number,
	read at: number,
	read rate: number,
	read least: number?,
}

-- One carried beast as its owner's client sees it: state key `trip` is a list of these. `isKept` is true for one
-- whose bar stops before it is empty, so that it does not wake up, and nil for the rest.
export type TripBeast = {
	read id: string,
	read species: string,
	read value: number,
	read at: number,
	read rate: number,
	read least: number?,
	read isKept: boolean?,
}

-- A Calm in progress: state key `calm`. `endsAt` is server time.
export type CalmView = { read endsAt: number, read targetUserId: number? }

-- Who calms the beast of the player, by the name everybody sees, and until when: state key `helper`.
export type HelperView = { read name: string, read endsAt: number }

-- What a player carries: how much it weighs and whether any of it is restless.
export type Load = { read weight: number, read restless: boolean }

export type EndReason = "delivered" | "lost" | "cancelled"

-- What woke a beast up: potholes, rocks, jumps, wild beasts, or a way too long for the Speed.
export type LossCause = "holes" | "rocks" | "jumps" | "rams" | "speed"

-- What the server tells one client about its own trip: a hazard they hit; what they got into for the first
-- time ever; a beast that got away, why,
-- how many times that hit them and the Speed that comforts them, 0 for none; one that got home with
-- `seconds` left and what it paid; one that a Calm put back to sleep at the last moment; one that another
-- player calmed, who, and whether that was the last moment; and one of another player that this one calmed,
-- whose, and what it paid, 0 for nothing. And, of two other players, that one saved at the last moment the
-- beast the other carried.
export type Notice =
	{ read kind: "bump", read hazard: Hazard }
	| { read kind: "watch", read obstacle: Tip }
	| { read kind: "lost", read cause: LossCause, read count: number, read speed: number }
	| { read kind: "close", read seconds: number, read coins: number }
	| { read kind: "saved" }
	| { read kind: "guard", read event: GuardEvent, read coins: number? }
	| { read kind: "helped", read name: string, read isLast: boolean }
	| { read kind: "thanked", read name: string, read coins: number }
	| {
		read kind: "rescue",
		read helper: string,
		read carrier: string,
		read species: string,
	}

-- What the service of the trips offers its peers. The session type comes as `S`, as in
-- Types/Economy: Types/Context passes Session.
export type TripApi<S> = {
	-- The ids of the beasts the player is carrying.
	read cargoOf: (session: S) -> { string },
	-- How many beasts the player is carrying: what a loop asks, since it makes no list.
	read countOf: (session: S) -> number,
	-- Ends the trip of the session as cancelled.
	read cancel: (session: S) -> (),
	-- How much the player carries and whether any of it is restless.
	read loadOf: (session: S) -> Load,
	-- The sleep bar of each beast the player carries.
	read metersOf: (session: S) -> { TripBeast },
	-- How many Calm charges the player has left.
	read calmChargesOf: (session: S) -> number,
	read BeastLoaded: Signal<S, string>,
	read BeastDelivered: Signal<S, string>,
	-- Fires when a carried beast wakes up and gets away, with the beast's id.
	read BeastEscaped: Signal<S, string>,
	read TripStarted: Signal<S>,
	-- With how many times something hit it on the way.
	read TripEnded: Signal<S, EndReason, number>,
	-- The bar of the carried beast `beastId`, and of no other, does not go below ProtectedSleep until it
	-- leaves the arms (the beast the tutorial asks for, decision D90). Only the first asked for counts;
	-- nil ends it.
	read setEscapeProtection: (session: S, beastId: string?) -> (),
	-- Asked by Carts before it breaks a cart whose cage is at 0: true while its cargo may still be
	-- saved, and the cart stays whole (decision D89).
	read holdsCage: (session: S) -> boolean,
	-- Whether the offer of a Second Chance is open: nothing else may happen to the cargo.
	read isEscaping: (session: S) -> boolean,
	-- Uses a Second Chance on the escape window that is open; false when none is.
	read rescue: (session: S) -> boolean,
	-- Stops every sleep bar of the session, also of what it loads later, from when `cause` is on until
	-- it is off; what the player runs into still takes from them. The night does (spec 007, J1).
	read hold: (session: S, cause: string, on: boolean) -> (),
	-- Fills the Calm charges; false when they are all there already.
	read refillCalm: (session: S) -> boolean,
	-- Whether somebody holds next to that beast to capture it.
	read isCapturing: (beastId: string) -> boolean,
	-- Only for DevTools: loads that wild beast and delivers it, through every check and signal of a
	-- capture and of a delivery, from wherever the player is. False, and nothing changes, when the
	-- player carries, has the escape window open, has a full pen or could not capture that beast.
	read bringHome: (session: S, beastId: string) -> boolean,
}

return {}
