--!strict
-- Goal: the shared types of what the player is asked to do next once the tutorial is over (spec 006): the
-- goals, what is known of a player for them and what the controller of the goals offers its peers.
local Collection = require(script.Parent.Collection)
local Economy = require(script.Parent.Economy)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- What a goal counts: beasts in the pen, Speed, levels of any upgrade, levels of those of the cart, an Epic
-- or better delivered, a biome open, a beast of a biome delivered, or rebirths.
export type Kind =
	"beasts"
	| "speed"
	| "upgrades"
	| "cart"
	| "epic"
	| "biome"
	| "beastOf"
	| "rebirths"

-- Where a goal is done: at a sleeping beast, on the treadmill or in the circle of a stand.
export type Place = "Beast" | "Treadmill" | "Upgrades" | "Rebirth" | "Biomes"

export type Goal = {
	-- The name of its text in Config/Copy/Goals.
	read Id: string,
	read Kind: Kind,
	-- How much of it the player needs.
	read Need: number,
	-- The biome of "biome" and "beastOf".
	read Biome: string?,
	read Place: Place,
	-- A rebirth takes what some goals ask for: from this many rebirths on, they are behind the player.
	read PassedAt: number?,
}

-- What is known of a player, the same on the server and on their client.
export type Facts = {
	read beasts: number,
	read speed: number,
	read rebirths: number,
	read upgrades: Economy.UpgradeLevels,
	-- The open ones, Meadow included.
	read biomes: { string },
	read collection: Collection.Obtained,
}

-- The goal in course as the HUD shows it. `number` is its place in the list, from 1.
export type GoalView = {
	read number: number,
	read goal: Goal,
	read have: number,
	read isMet: boolean,
	-- The coins it pays now.
	read reward: number,
}

-- What a client's goals controller offers; ClientContext wraps it.
export type GoalControlsApi = {
	-- Whether the tutorial is over: from then on the HUD guides the player.
	read hasStarted: () -> boolean,
	-- The goal in course, or nil in the tutorial and once all are done.
	read view: () -> GoalView?,
	-- How much of the next rebirth the player has, from 0 to 1; nil in the tutorial and after the last one.
	read rebirthProgress: () -> number?,
	-- Asks the server for the coins of the goal in course, if it is met.
	read claim: () -> (),
	read isClaiming: () -> boolean,
	-- Has the arrow lead to where the goal in course is done, or to the circle of the rebirth.
	read lead: () -> (),
	read leadToRebirth: () -> (),
	-- Fires when anything of the above may have changed, a few times a second while the player trains.
	read Changed: Signal<>,
	-- Fires with the coins of a goal the server paid.
	read Claimed: Signal<number>,
	-- Fires with the code of the server's refusal of a claim.
	read Refused: Signal<string>,
}

return {}
