--!strict
-- SimState: the simulated player of tests/balance: what it has, where it stands, what the game it
-- plays has and what happened to it. HuntSim, BalanceSim and ProgressSim move it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Night = require(ReplicatedStorage.Shared.Config.Night)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

type Point = WorldLayout.Point
type PenEntry = Economy.PenEntry
type Uncollected = Economy.Uncollected
type UpgradeName = Economy.UpgradeName

export type Options = { read seed: number, read plot: number, read seconds: number }
export type EventKind =
	"delivered"
	| "sold"
	| "collected"
	| "bought"
	| "biome"
	| "reward"
	| "goal"
	| "trained"
	| "rebirth"
export type Event = {
	read at: number,
	read kind: EventKind,
	read detail: string,
	read coins: number,
}
-- What the simulated game has: its biomes, in order, whether the rebirths give carts, whether a
-- full pen sells its worst beast for a better one (decision D66), whether beasts have a size (D96),
-- whether the player goes for the species its collection misses, whether a biome completed pays its
-- reward (D95), whether the goals after the tutorial pay theirs (spec 006) and whether it has the nights
-- of every five minutes: a Golden Moon and the stray of the farthest biome (spec 007, J1).
export type World = {
	read biomes: { string },
	read carts: boolean,
	read swaps: boolean,
	read sizes: boolean,
	read collects: boolean,
	read rewards: boolean,
	read goals: boolean,
	read nights: boolean,
}

export type State = {
	now: number,
	at: Point,
	coins: number,
	-- The Speed the player walks and carries with; 0 in BalanceSim.run.
	speed: number,
	pen: { PenEntry },
	pending: Uncollected,
	-- Read and written by upgrade name, so a map rather than the record Economy.UpgradeLevels.
	levels: { [UpgradeName]: number },
	-- The biomes bought; those the world has are in `world.biomes` (BiomeRules).
	biomes: { string },
	read world: World,
	-- The slots of the cart; 0 without one, when the player carries one beast in its arms.
	slots: number,
	-- When the first beast of each species and of each biome was delivered.
	speciesAt: { [string]: number },
	firstHuntAt: { [string]: number },
	-- How many goals were collected.
	goalsDone: number,
	-- The number of the night whose stray the player took last; 0 before the first one.
	strayNight: number,
	-- When the reward of each biome was collected.
	rewardAt: { [string]: number },
	events: { Event },
	-- The generator of every mutation, and that of every size: its own, so that the mutations of a
	-- seed are the same with sizes and without them (decision D96).
	read rng: Random,
	read sizeRng: Random,
	read plot: WorldLayout.Plot,
	read seconds: number,
	-- What the clock of the nights says when the player enters.
	read nightsFrom: number,
}

-- The biome whose generator the server rolls every size with (Services/Beasts/Population).
local SIZE_BIOME = "Meadow"
-- How far apart the players of two seeds enter the game, on the clock of the nights: some days and a part of
-- a night.
local NIGHTS_APART = 86400 * 3 + 137
-- The passes of the player: none.
local BONUS = 1
-- The Speed of a player who never trained: that of a new player (R001-T052).
local NEW_PLAYER_SPEED = 0

local SimState = {}

-- How far `a` is from `b` on the ground, in studs.
function SimState.distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- A new player at the spawn of plot `options.plot` of `world`, with the generators of the seed
-- `options.seed`, who plays until `options.seconds`.
function SimState.new(options: Options, world: World): State
	local plot = WorldLayout.plot(options.plot)
	return {
		now = 0,
		at = plot.spawn,
		coins = 0,
		speed = NEW_PLAYER_SPEED,
		pen = {},
		pending = { value = 0, at = 0, rate = 0 },
		levels = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		biomes = {},
		world = world,
		slots = 0,
		speciesAt = {},
		firstHuntAt = {},
		goalsDone = 0,
		strayNight = 0,
		rewardAt = {},
		events = {},
		rng = Random.new(options.seed),
		sizeRng = SpawnRules.rngFor(options.seed, SIZE_BIOME, "sizes"),
		plot = plot,
		seconds = options.seconds,
		nightsFrom = options.seed * NIGHTS_APART,
	}
end

-- The clock of the nights for the state's player: each seed enters the game at another moment of another day.
function SimState.nightClock(state: State): number
	return state.nightsFrom + state.now
end

-- The number of the last night that ended since the state's player is in the game; nil before the first.
function SimState.lastDawn(state: State): number?
	local clock = SimState.nightClock(state)
	local index = math.floor(clock / Night.EverySeconds)
	local _, endsAt = NightRules.spanOf(index)
	if clock < endsAt then
		index -= 1
		_, endsAt = NightRules.spanOf(index)
	end
	return if endsAt >= state.nightsFrom then index else nil
end

-- Adds an event of `kind` at the state's time, with its balance.
function SimState.record(state: State, kind: EventKind, detail: string)
	table.insert(
		state.events,
		{ at = state.now, kind = kind, detail = detail, coins = state.coins }
	)
end

-- Goes from where the player is to `point` at `studsPerSecond`.
function SimState.walkAt(state: State, point: Point, studsPerSecond: number)
	state.now += SimState.distance(state.at, point) / studsPerSecond
	state.at = point
end

-- Walks from where the player is to `point`, carrying nothing, with the state's Speed.
function SimState.walkTo(state: State, point: Point)
	SimState.walkAt(state, point, MovementRules.walkSpeed(state.speed))
end

-- The coins per second of the state's pen, with its Feeder level.
function SimState.penRate(state: State): number
	return EconomyRules.rate(state.pen, state.levels.Feeder, BONUS)
end

return SimState
