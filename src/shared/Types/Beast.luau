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

return {}
