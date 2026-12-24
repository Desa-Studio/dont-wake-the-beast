--!strict
-- Trip: the shared types of a trip on foot: hazards, the mood of a carried beast, its sleep bar,
-- the Calm and the load, and what the service of the trips offers its peers. Every instant in them
-- is server time (decision D53).
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

export type Hazard = "pothole" | "rock" | "ram" | "jump"

export type Mood = "Asleep" | "Restless" | "Awake"

-- The sleep bar of one carried beast as a function of time (SleepRules reads it).
export type SleepState = { read value: number, read at: number, read rate: number }

-- One carried beast as its owner's client sees it: state key `trip` is a list of these.
export type TripBeast = {
	read id: string,
	read species: string,
	read value: number,
	read at: number,
	read rate: number,
}

-- A Calm in progress: state key `calm`. `endsAt` is server time.
export type CalmView = { read endsAt: number, read targetUserId: number? }

-- What a player carries: how much it weighs and whether any of it is restless.
export type Load = { read weight: number, read restless: boolean }

export type EndReason = "delivered" | "lost" | "cancelled"

-- What the server tells one client about its own trip.
export type Notice = { read kind: "bump", read hazard: Hazard }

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
	read TripEnded: Signal<S, EndReason>,
	-- While on, no bar of what is carried now goes below ProtectedSleep; it ends with the trip
	-- (the first beast of the tutorial, decision D90).
	read setEscapeProtection: (session: S, on: boolean) -> (),
	-- Asked by Carts before it breaks a cart whose cage is at 0: true while its cargo may still be
	-- saved, and the cart stays whole (decision D89).
	read holdsCage: (session: S) -> boolean,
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
