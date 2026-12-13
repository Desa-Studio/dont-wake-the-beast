--!strict
-- Trip: the shared types of a trip on foot: hazards, the mood of a carried beast, its sleep bar,
-- the Calm and the load. Every instant in them is server time (decision D53).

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

return {}
