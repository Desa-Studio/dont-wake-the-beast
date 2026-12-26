--!strict
-- Collection: the species and mutations a player has delivered, the reward of each biome and what
-- the service and the controller of the collection offer their peers (decision D95).
local Beast = require(script.Parent.Beast)
local Economy = require(script.Parent.Economy)
local Packages = require(script.Parent.Packages)
local Result = require(script.Parent.Result)

type Signal<T...> = Packages.Signal<T...>

-- What a beast counts as in the collection: its mutation, or Normal without one. Its size does not
-- count.
export type Form = "Normal" | Beast.Mutation

-- What was noted, by species and then by Form. Saved data: a species or a form this server does not
-- know stays, and nobody shows it.
export type Obtained = { [string]: { [string]: boolean } }

-- State key `collection`: what was noted and the biomes whose reward was collected.
export type CollectionView = {
	read obtained: Obtained,
	read claimed: { [string]: boolean },
}

-- The reward of a biome: species missing, all four there, or collected.
export type ClaimState = "open" | "ready" | "claimed"

-- What Collection offers its peers. The session type comes as `S`, as in Types/Economy.
export type CollectionApi<S> = {
	read has: (session: S, speciesId: string) -> boolean,
	-- Notes a beast the player got by another way than a delivery, with its reward to collect if it is new.
	read add: (session: S, entry: Economy.PenEntry) -> (),
	-- Pays what waits for a species, all its forms at once: what the player asks for in the collection, and the
	-- tutorial while they cannot open it.
	read claimSpecies: (session: S, species: string) -> Result.Result<number>,
	-- Whether every species that is not Legendary is noted.
	read isComplete: (session: S) -> boolean,
	-- Fires with a species or a mutation the player did not have.
	read Noted: Signal<S, string, Form>,
}

-- What a client's collection controller reads and asks for; ClientContext wraps it. The request is
-- fire and forget; a refusal comes back through Refused with its code.
export type CollectionControlsApi = {
	-- Whether the server already sent the collection.
	read isLoaded: () -> boolean,
	read view: () -> CollectionView,
	-- Asks for the reward of `biome`.
	read claim: (biome: string) -> (),
	-- The biome whose claim waits: from the request until the server refuses it or shows it collected.
	-- Nil while none does. Changed fires when it changes.
	read claiming: () -> string?,
	read Changed: Signal<>,
	-- Fires with the biome and the coins its reward paid.
	read Claimed: Signal<string, number>,
	-- The species and mutations whose own reward waits (spec 007).
	read due: () -> Obtained,
	-- Asks for the reward of `species`, all its forms at once.
	read claimSpecies: (species: string) -> (),
	read isClaiming: (species: string) -> boolean,
	-- Fires with the species and the coins it paid.
	read SpeciesClaimed: Signal<string, number>,
	read Refused: Signal<string>,
}

return {}
