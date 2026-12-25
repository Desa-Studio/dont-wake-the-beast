--!strict
-- Biome: the biomes a profile may name, the Legendary alive and what the services and the
-- controller of the biomes offer their peers (decisions D78 and D81).
local Packages = require(script.Parent.Packages)
local SessionTypes = require(script.Parent.Session)

type Signal<T...> = Packages.Signal<T...>
type Session = SessionTypes.Session

export type BiomeName = "Meadow" | "Swamp" | "Canyon" | "Frost" | "Volcano"

-- A Legendary alive somewhere and where it sleeps: state key `legendary` (decision D81). The server always says
-- where; without it, it counts as in the middle of where they sleep.
export type LegendaryView = {
	read species: string,
	read biome: string,
	read at: { read x: number, read z: number }?,
}

-- One step of the story of a Legendary that somebody caught: state key `legendaryStory` (spec 007, J1).
-- `who` is the name other players see over that player; `biome`, where it got away, out of the base;
-- `plot`, the one it got home to. Each step has a `number` of its own.
export type LegendaryStage = "caught" | "escaped" | "home"
export type LegendaryStory = {
	read number: number,
	read stage: LegendaryStage,
	read species: string,
	read who: string,
	read biome: string?,
	read plot: number?,
}

-- What a client's biomes and Legendary controller reads and asks for; ClientContext wraps it.
export type BiomeControlsApi = {
	-- The open biomes, Meadow first, as the server last sent them.
	read owned: () -> { string },
	read isOpen: (biome: string) -> boolean,
	-- The Legendary alive, or nil while there is none.
	read legendary: () -> LegendaryView?,
	-- Asks the server to open `biome` for coins; a refusal comes back through Refused.
	read buy: (biome: string) -> (),
	-- The biome whose purchase waits: from the request until the server refuses it or shows the
	-- biome open. Nil while none does.
	read buying: () -> string?,
	-- Fires with what `buying` answers now.
	read BuyingChanged: Signal<string?>,
	-- Fires with a biome the player has just bought, after Changed.
	read Bought: Signal<string>,
	read Changed: Signal<>,
	-- Fires with every message about the Legendary, even one equal to the last: two in a row of the
	-- same biome are two.
	read LegendaryChanged: Signal<LegendaryView?>,
	-- Fires with each step of the story of a Legendary, as it happens.
	read LegendaryStory: Signal<LegendaryStory>,
	-- Fires with the code of the server's refusal of a purchase.
	read Refused: Signal<string>,
}

export type BiomesApi = {
	-- Meadow always; another one when the profile bought it. False without a loaded profile.
	read isOpen: (session: Session, biome: string) -> boolean,
	-- The open biomes, Meadow first, in the order of Config.World.BiomeOrder.
	read ownedOf: (session: Session) -> { string },
	-- Opens `biome` without charging (BuyBiome after Wallet, DevTools): adds it to the profile,
	-- publishes, fires BiomeOpened and asks for saveSoon. False, and no change, when it is open
	-- already, is not in Config.Biomes or the session is not ready.
	read open: (session: Session, biome: string) -> boolean,
	read BiomeOpened: Signal<Session, string>,
}

export type LegendaryApi = {
	-- The id of the Legendary alive, or nil.
	read current: () -> string?,
	-- Spawns the next one now; nil when it cannot.
	read spawnNow: () -> string?,
}

-- Every biome a profile may name, in the order a player reaches them (spec).
local Names: { BiomeName } = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" }
table.freeze(Names)

return { Names = Names }
