--!strict
-- Analytics: what the game measures (decision D91), one event at a time, and where it sends it.
-- No event names the player.

-- `step`: a mark of the first session's funnel. `economy`: coins that came in or went out, with
-- `amount` always above 0. `custom`: an event of our own with its fields as text.
export type Event =
	{ read kind: "step", read step: number, read name: string }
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

export type Sink = { read send: (player: Player, event: Event) -> () }

return {}
