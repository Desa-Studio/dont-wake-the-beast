--!strict
-- SimState: the simulated player of tests/balance: what it has, where it stands, what the game it
-- plays has and what happened to it. HuntSim, BalanceSim and ProgressSim move it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Night = require(ReplicatedStorage.Shared.Config.Night)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local StarRules = require(ReplicatedStorage.Shared.Rules.StarRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local CollectionTypes = require(ReplicatedStorage.Shared.Types.Collection)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)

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
	| "find"
	| "goal"
	| "giant"
	| "peddled"
	| "mother"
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
-- reward (D95), whether each new species and mutation pays its own (spec 007), whether the goals after the
-- tutorial pay theirs (spec 006) and whether it has the nights of every five minutes: a Golden Moon and the
-- stray of the farthest biome (spec 007, J1).
export type World = {
	read biomes: { string },
	read carts: boolean,
	read swaps: boolean,
	read sizes: boolean,
	read collects: boolean,
	read rewards: boolean,
	read finds: boolean,
	read goals: boolean,
	-- Whether those goals go on past the list, with the big ones and the errands (spec 009).
	read errands: boolean?,
	-- Whether the player pops every bubble of the treadmill, and whether they help others as often as it
	-- pays, on their way (spec 009): the most both can give. Nobody has to.
	read bubbles: boolean?,
	read helps: boolean?,
	-- Whether they buy from the night peddler all they can pay (spec 009, K).
	read peddler: boolean?,
	read nights: boolean,
	-- Whether every trip arrives just in time and is paid for it, and whether one of every `losesEvery`
	-- trips loses its beast half way home, with the Speed that comforts it or without (spec 007, J2).
	read close: boolean?,
	read losesEvery: number?,
	read comforts: boolean?,
	-- Whether a star falls every other night and the player gets its beast every time, of the species it
	-- hunts (spec 007, J4): the most it can give. None when nil.
	read stars: boolean?,
	-- When the first giant wakes up, for a player who calms every one of them alone (spec 007, G1); none
	-- when nil.
	read giants: number?,
	-- Whether the Dream Bed is never empty: the beast that gains the most sleeps in it (spec 010, P). No bed
	-- when nil.
	read dreams: boolean?,
	-- Whether the mothers run after the player, who always gets away clean (spec 009, L); none when nil.
	read mothers: boolean?,
	-- Whether the player, with the coins of its next rebirth, still goes for every new species as soon as it is
	-- reach and looks at its pen every few minutes; nil trains until it rebirths (spec 011, AE).
	read seeks: boolean?,
	-- When a Golden Hour begins, in the player's time, and whether it is switched on (spec 012, AS). Without the
	-- first the player enters at any moment of any week.
	read hourAt: number?,
	read hour: boolean?,
	-- Whether the player goes for the beast that gives the most of all in sight, with its mutation (SightSim): the
	-- most a mutation can give. Without it, it takes any of the best species.
	read picks: boolean?,
	-- Whether the player does what the line of goals says up to its first rebirth, for the beasts that it lays near;
	-- without it, it hunts on its own, and is reborn before most of them (spec 015).
	read obeys: boolean?,
}

-- The beasts of the map for who picks: when each spot that is empty fills, on the clock of the nights, whether
-- the Golden Hour turned those that slept, the last night that was looked at and those its Golden Moon turned.
export type Sight = {
	read records: { Beast.Record },
	bornAt: { [string]: number },
	hasTurned: boolean,
	night: number,
	read moonlit: { [string]: boolean },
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
	-- What was noted in the collection.
	formsHad: CollectionTypes.Obtained,
	-- How many dreams ended in the Dream Bed.
	dreamsDone: number,
	-- How many goals were collected.
	goalsDone: number,
	-- What was done of the goals past them (spec 009).
	read tally: Goal.Tally,
	-- When the last errand was paid, or the first one began.
	errandAt: number,
	-- How many of its events the goals have seen: a trip between two of them counts what came home after.
	seen: number,
	-- Until when helping others was paid.
	helpedAt: number,
	-- The last visit of the peddler they went to, and until when an Energy Drink runs.
	peddlerVisit: number,
	drinkUntil: number,
	-- The number of the night whose stray the player took last; 0 before the first one.
	strayNight: number,
	-- When the reward of each biome was collected.
	rewardAt: { [string]: number },
	events: { Event },
	-- The generator of every mutation, and that of every size: its own, so that the mutations of a
	-- seed are the same with sizes and without them (decision D96).
	read rng: Random,
	read sizeRng: Random,
	-- What each star makes, and when the next one falls.
	read starRng: Random,
	starAt: number,
	-- Whether a star made one of those of the last trip.
	isStarred: boolean,
	-- What decides whether each mother comes, and whether one did already.
	read motherRng: Random,
	metMother: boolean,
	-- When the next giant wakes up, and how many did.
	giantAt: number,
	giantTurn: number,
	read plot: WorldLayout.Plot,
	read seconds: number,
	-- What the clock of the nights says when the player enters.
	read nightsFrom: number,
	-- What sleeps on the map; nil for who does not pick.
	sight: Sight?,
}

-- The biome whose generator the server rolls every size with (Services/Beasts/Population).
local SIZE_BIOME = "Meadow"
-- How far apart the players of two seeds enter the game, on the clock of the nights: some days and a part of
-- a night.
local NIGHTS_APART = 86400 * 3 + 137
-- Sets the generator of the stars apart from the others of its seed.
local STAR_SALT = 7919
-- The same, for the mothers.
local MOTHER_SALT = 104729
-- The passes of the player: none.
local BONUS = 1
-- The Speed of a player who never trained: that of a new player (R001-T052).
local NEW_PLAYER_SPEED = 0

local SimState = {}

-- How far `a` is from `b` on the ground, in studs.
function SimState.distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- What the clock of the nights says as the player of `seed` enters `world`: with a Golden Hour, one of another week
-- each.
local function nightsFrom(seed: number, world: World): number
	local usual = seed * NIGHTS_APART
	return if world.hourAt then GoldenHourRules.spanOf(usual * 7) - world.hourAt else usual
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
		formsHad = {},
		firstHuntAt = {},
		dreamsDone = 0,
		goalsDone = 0,
		tally = { big = {}, giant = false, errands = 0, count = 0 },
		errandAt = 0,
		seen = 0,
		helpedAt = 0,
		peddlerVisit = -1,
		drinkUntil = 0,
		strayNight = 0,
		rewardAt = {},
		events = {},
		rng = Random.new(options.seed),
		sizeRng = SpawnRules.rngFor(options.seed, SIZE_BIOME, "sizes"),
		starRng = Random.new(options.seed + STAR_SALT),
		starAt = StarRules.nextFall(0),
		isStarred = false,
		motherRng = Random.new(options.seed + MOTHER_SALT),
		metMother = false,
		giantAt = world.giants or math.huge,
		giantTurn = 0,
		plot = plot,
		seconds = options.seconds,
		nightsFrom = nightsFrom(options.seed, world),
		sight = nil,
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

-- Whether the state's player has brought a Rare, the last thing the tutorial asks for but an upgrade.
function SimState.hasLearned(state: State): boolean
	for species in state.speciesAt do
		if BeastRegistry.get(species).rarity == "Rare" then
			return true
		end
	end
	return false
end

-- The coins per second of the state's pen, with its Feeder level.
function SimState.penRate(state: State): number
	return EconomyRules.rate(state.pen, state.levels.Feeder, BONUS)
end

return SimState
