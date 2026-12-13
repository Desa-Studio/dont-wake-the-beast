--!strict
-- Beast: the shared types that describe a beast species and its lifecycle.

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"

export type Species = {
	read id: string,
	read name: string,
	read biome: string,
	read rarity: Rarity,
	read weight: number,
	read sleepDrain: number,
	read cageDamage: number,
	read coinsPerSecond: number,
}

export type State = "Sleeping" | "Carried" | "Loose" | "Penned" | "Gone"

export type Event =
	"Captured"
	| "Delivered"
	| "Escaped"
	| "Caught"
	| "Expired"
	| "Cancelled"
	| "Respawned"

-- One beast of the world, as the server holds it.
export type Record = {
	id: string,
	species: string,
	mutation: string?,
	state: State,
	position: Vector3,
	-- The UserId of the player whose arms the beast is in; only while it is Carried.
	carrier: number?,
}

return {}
