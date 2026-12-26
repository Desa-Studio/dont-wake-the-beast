--!strict
-- Goal: the shared types of what the player is asked to do next once the tutorial is over (spec 006): the
-- goals, what is known of a player for them and what the controller of the goals offers its peers.
local Beast = require(script.Parent.Beast)
local Collection = require(script.Parent.Collection)
local Economy = require(script.Parent.Economy)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- What a goal counts: beasts in the pen, Speed, levels of any upgrade, levels of those of the cart, an Epic
-- or better delivered, a biome open, a beast of a biome delivered, or rebirths. Those of spec 009: a beast
-- with a mutation or a Legendary delivered, species delivered, a pen without room, a giant calmed, or
-- what the errand in course asks for (Task). Those of specs 010 and 011 are for a first time: an Energy Drink, the
-- beast of another player calmed and a nap in the Dream Bed.
export type Kind =
	"beasts"
	| "speed"
	| "upgrades"
	| "cart"
	| "epic"
	| "biome"
	| "beastOf"
	| "rebirths"
	| "mutant"
	| "legendary"
	| "species"
	| "fullPen"
	| "giant"
	| "drink"
	| "help"
	| "nap"
	| "errand"

-- What an errand asks for: beasts at home, seconds on the treadmill, a sleeping giant seen from near or an
-- upgrade bought.
export type Task = "bring" | "train" | "visit" | "upgrade"

-- Where a goal is done: at a sleeping beast, on the treadmill in the circle of a stand, by a giant or, for "Pen", in
-- the window of the pen, which opens anywhere. "Plate" is where the coins of the pen are collected.
export type Place =
	"Beast"
	| "Treadmill"
	| "Upgrades"
	| "Rebirth"
	| "Biomes"
	| "Giant"
	| "Pen"
	| "Plate"

-- A beast for one player: its species, its mutation and its size, if any, whether its mother minds, and how deep in
-- the strip of the first biome it sleeps, whichever its own is.
export type Lay = {
	read Species: string,
	read Along: number,
	read Mutation: Beast.Mutation?,
	read Size: Beast.Size?,
	read Mother: Beast.Mother?,
}

export type Goal = {
	-- The name of its text in Config/Copy/Goals.
	read Id: string,
	read Kind: Kind,
	-- How much of it the player needs.
	read Need: number,
	-- The biome of "biome" and "beastOf", and of the beasts of an errand.
	read Biome: string?,
	-- What an errand is about, and which beasts one of "bring" counts: of this rarity or better, any when nil.
	read Task: Task?,
	read Rarity: Beast.Rarity?,
	-- One that takes long is asked for once the player has this share of it, and until then an errand is; at
	-- once when nil. With 1 it is never asked for: it is paid when it happens.
	read AskFrom: number?,
	read Place: Place,
	-- One of Big that does not wait for the end of the list: how many goals of it go before.
	read From: number?,
	-- One of Big that goes between two of the list, in the order of Big: only who did so many of it is asked for it,
	-- and before the next one (spec 013).
	read After: number?,
	-- The beast that sleeps near for who is asked for it, and for nobody else. An errand with one and no Rarity counts
	-- only another like it.
	read Lay: Lay?,
	-- It pays what the pen makes in so many seconds; Config/Goals.RewardSeconds when nil.
	read Seconds: number?,
	-- Whether who has it done already when its turn comes is paid at once, and never reads it.
	read Skips: boolean?,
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
	read coins: number,
	-- How many beasts the pen holds.
	read penSpace: number,
	-- Whether the player ever helped to calm a giant.
	read giant: boolean,
	-- The coins they paid for an Energy Drink, the first since that goal is theirs; nil without one. And
	-- whether they ever calmed the beast of another player.
	read drank: number?,
	read helped: boolean,
	-- Whether a beast of theirs ever went to the Dream Bed; and whether one of the pen would grow in it now,
	-- which the server does not say.
	read tucked: boolean?,
	read canTuck: boolean?,
	-- The biomes of which only a beast came home before they opened: that is not one hauled from there.
	read early: { [string]: boolean }?,
	-- The Legendary that sleeps now where the player may go, if they can get it home; the server says none.
	read legendary: string?,
	-- The open biomes whose most common beasts they can get home now; the server says none.
	read within: { string }?,
	-- Whether one with a mutation sleeps near that they can get home now; the server says none.
	read mutant: boolean?,
	-- Whether another player near needs a Calm that they can give now; the server says none.
	read calls: boolean?,
}

-- What a player did of the goals of Config/Goals.Big, by Id, and of the errands (spec 009). Saved, and state
-- key `goalTally`. `big` also has a mark for what the goals of a first time wait for: Config/Goals.Deeds.
export type Tally = {
	big: { [string]: boolean },
	giant: boolean,
	-- The errands paid, and what the one in course counts so far.
	errands: number,
	count: number,
}

-- The goal the line asks for or pays. `number` is what ClaimGoal calls it: its place in Config/Goals.List,
-- then in Big, then in Errands.
export type Step = { read number: number, read goal: Goal, read isMet: boolean }

-- The goal in course as the HUD shows it: a Step, `have` of `need`, and the coins it pays now.
export type GoalView = {
	read number: number,
	read goal: Goal,
	read have: number,
	read need: number,
	read isMet: boolean,
	read reward: number,
	-- The giant to go and see, in an errand that asks for it: its name in Config/Giant.
	read giant: string?,
}

-- What a client's goals controller offers; ClientContext wraps it.
export type GoalControlsApi = {
	-- The goal in course, or nil in the tutorial.
	read view: () -> GoalView?,
	-- How much of the next rebirth the player has, from 0 to 1; nil in the tutorial and after the last one.
	read rebirthProgress: () -> number?,
	-- Asks the server for the coins of the goal in course, if it is met.
	read claim: () -> (),
	read isClaiming: () -> boolean,
	-- Shows the way to where the goal in course is done, or to the rebirth: the arrow leads there or, for who
	-- is beside the stand or pulls the cart, its window opens.
	read lead: () -> (),
	-- Where the beast that the goal in course has near for the player sleeps; nil without one.
	read beastAt: () -> { read x: number, read z: number }?,
	read leadToRebirth: () -> (),
	-- The coins that wait on the pen of who was away while it made them, until they collect them; nil then, and
	-- the way there.
	read prize: () -> number?,
	read leadToPrize: () -> (),
	-- The biome that who can rebirth should open before, since a rebirth takes the coins they nearly have for it,
	-- with how many they have; nil without one. And the way to where it is opened.
	read biomeFirst: () -> GoalView?,
	read leadToBiome: () -> (),
	-- Whether who opened the pen for a first nap and tucked nobody in is sent for another beast now, and the way to it.
	read wantsAnother: () -> boolean,
	read leadToAnother: () -> (),
	-- Hears which goal the HUD says now, by its Id; nil for none or for another thing. A first nap is asked
	-- for only so long.
	read noteShown: (goal: string?) -> (),
	-- Fires when anything of the above may have changed, a few times a second while the player trains.
	read Changed: Signal<>,
	-- Fires with the code of the server's refusal of a claim.
	read Refused: Signal<string>,
}

-- What the service of the goals offers its peers.
export type GoalsApi<S> = {
	-- Fires with each goal a player was paid and its number, as ClaimGoal counts them.
	read Claimed: Packages.Signal<S, Goal, number>,
}

return {}
