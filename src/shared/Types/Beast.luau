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

-- A rare variant a beast may spawn with; it multiplies the coins the beast gives (decision D67).
export type Mutation = "Golden" | "Crystal" | "Shadow"

-- How big a beast is; a normal one has no size (decision D96).
export type Size = "Small" | "Large"

export type State = "Sleeping" | "Carried" | "Loose" | "Penned" | "Gone"

export type Event =
	"Captured"
	| "Delivered"
	| "Escaped"
	| "Caught"
	| "Expired"
	| "Cancelled"
	| "Respawned"
	| "Vanished"

-- The mother of one laid for a player, who gets up whenever they take it: "Kind" takes nothing, as the first one of a
-- player, and "Real" bites as any other does.
export type Mother = "Kind" | "Real"

-- One beast of the world, as the server holds it.
export type Record = {
	id: string,
	species: string,
	mutation: Mutation?,
	size: Size?,
	state: State,
	position: Vector3,
	-- The UserId of the player whose arms the beast is in; only while it is Carried.
	carrier: number?,
	-- The UserId of the player who lost it; only while it is Loose.
	lostBy: number?,
	-- The biome it wandered into, for a beast that sleeps out of its own (spec 007): who has that one
	-- open may capture it. It keeps it for good.
	stray: string?,
	-- The UserId of the new player it was laid for, near the entrance (spec 009). Nobody else sees it but in
	-- their arms, wakes it or takes it (spec 013).
	laidFor: number?,
	-- Its mother, for one laid for a player that has her get up; the others sleep on.
	mother: Mother?,
	-- Whether it got away awake, and runs; only while it is Loose.
	awake: boolean?,
	-- What its bar will hold when somebody takes it up; only while it is Loose and lies asleep.
	sleep: number?,
}
-- What one laid for a player has of its own.
export type LaidForm = { read mutation: Mutation?, read size: Size?, read mother: Mother? }
-- How a beast gets away awake: the way it faces when it lands and the way it runs off, both
-- directions on the ground of length 1; without them, as it lay and anywhere.
export type Flight = { read facing: Vector3?, read away: Vector3? }
-- The model of a beast also shows, for the clients: `Mood` while it is Carried, and `LostBy` and
-- `Awake` while it is Loose.

-- Every rarity, from the most common to the rarest: the order Config/Validate checks the balance
-- in and Rules/BeastRegistry lists the species in.
local Rarities: { Rarity } = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
table.freeze(Rarities)

-- Every mutation, from the most common to the rarest.
local Mutations: { Mutation } = { "Golden", "Crystal", "Shadow" }
table.freeze(Mutations)

-- Every size but the normal one, from the smallest to the largest.
local Sizes: { Size } = { "Small", "Large" }
table.freeze(Sizes)

return { Rarities = Rarities, Mutations = Mutations, Sizes = Sizes }
