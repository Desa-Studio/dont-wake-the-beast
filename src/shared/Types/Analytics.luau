--!strict
-- Analytics: what the game measures (decision D91), one event at a time, and where it sends it.
-- No event names the player.

-- `step`: a mark of the first session's funnel. `funnel`: a step of another one, which each player goes through once.
-- `economy`: coins that came in or went out, with
-- `amount` always above 0. `custom`: an event of our own with its fields as text.
export type Event =
	{ read kind: "step", read step: number, read name: string }
	| { read kind: "funnel", read funnel: string, read step: number, read name: string }
	| {
		read kind: "economy",
		read flow: "Source" | "Sink",
		read amount: number,
		read balance: number,
		read transaction: "Gameplay" | "Shop" | "IAP",
		read sku: string,
	}
	| {
		read kind: "custom",
		read name: string,
		read value: number,
		read fields: { string },
	}

-- What a player was at when they left: a mother after them, or a while before; a beast that got away a while before;
-- one in their arms, the treadmill or nothing of that; or they never got in.
export type LeftAt = "Mother" | "Escape" | "Carrying" | "Training" | "Walking" | "Loading"

-- How much an event is worth when a player sends too many: the key ones go out for longer than the rest, and the spare
-- ones, which cost a player nothing to repeat, are the first to stop.
export type Worth = "Key" | "Usual" | "Spare"

export type Sink = { read send: (player: Player, event: Event) -> () }

return {}
