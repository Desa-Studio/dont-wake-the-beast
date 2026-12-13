--!strict
-- BalanceSim: a deterministic new player of Meadow, built on the real rules and Config, that turns
-- the pace goal "the first upgrade within 3 minutes" into a test (task R001-T043). The player walks
-- with the Speed of its state, hunts the species with the most coinsPerSecond whose indicator is
-- reach for that Speed, carries it home without bumps, Sprint or Calm, collects on the plate and
-- buys the cheapest upgrade it can pay, never one that needs a cart. `run` plays a new player who
-- never trains; ProgressSim reuses the steps with the treadmill and the rebirths (R001-T056).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

type Point = WorldLayout.Point
type PenEntry = Economy.PenEntry
type Uncollected = Economy.Uncollected
type UpgradeName = Economy.UpgradeName

export type Options = { read seed: number, read plot: number, read seconds: number }
export type EventKind = "delivered" | "collected" | "bought" | "trained" | "rebirth"
export type Event = {
	read at: number,
	read kind: EventKind,
	read detail: string,
	read coins: number,
}

-- Where the simulated player hunts: the middle of a species' band, x = 0 (the card's choice).
type Target = { read species: Beast.Species, read point: Point }

export type State = {
	now: number,
	at: Point,
	coins: number,
	-- The Speed the player walks and carries with; 0 in `run`.
	speed: number,
	pen: { PenEntry },
	pending: Uncollected,
	-- Read and written by upgrade name, so a map rather than the record Economy.UpgradeLevels.
	levels: { [UpgradeName]: number },
	events: { Event },
	read rng: Random,
	read plot: WorldLayout.Plot,
	read seconds: number,
}

local BIOME = "Meadow"
-- No passes before sprint 6.
local BONUS = 1
-- The Speed of the player of `run`, who never trains: that of a new player (R001-T052).
local NEW_PLAYER_SPEED = 0

local BalanceSim = {}

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- The middle of the band of `speciesId` in Meadow, at x = 0.
local function bandCenter(speciesId: string): Point
	local strip = WorldLayout.biome(BIOME)
	for _, band in Biomes[BIOME].Species do
		if band.species == speciesId then
			return { x = 0, z = -(strip.start + (band.from + band.to) / 2 * strip.length) }
		end
	end
	error(`species "{speciesId}" has no band in {BIOME}`)
end

-- The species with the most coinsPerSecond whose indicator from its band to `home` is reach for a
-- player with `speed`.
local function chooseTarget(home: Point, speed: number): Target
	local best: Target? = nil
	for _, species in BeastRegistry.inBiome(BIOME) do
		if species.rarity == "Legendary" then
			continue -- no band: it appears on its own (decision D81)
		end
		local point = bandCenter(species.id)
		local mark = MovementRules.indicator(
			speed,
			species.weight,
			species.sleepDrain,
			distance(point, home)
		)
		if
			mark == "reach"
			and (best == nil or species.coinsPerSecond > best.species.coinsPerSecond)
		then
			best = { species = species, point = point }
		end
	end
	assert(best, `no species of {BIOME} is reach from the delivery zone`)
	return best
end

-- Adds an event of `kind` at the state's time, with its balance.
function BalanceSim.record(state: State, kind: EventKind, detail: string)
	table.insert(
		state.events,
		{ at = state.now, kind = kind, detail = detail, coins = state.coins }
	)
end

-- Walks from where the player is to `point`, carrying nothing, with the state's Speed.
function BalanceSim.walkTo(state: State, point: Point)
	local studsPerSecond = MovementRules.walkSpeed(state.speed)
	state.now += distance(state.at, point) / studsPerSecond
	state.at = point
end

local function walkAt(state: State, point: Point, studsPerSecond: number)
	state.now += distance(state.at, point) / studsPerSecond
	state.at = point
end

-- The coins per second of the state's pen, with its Feeder level.
function BalanceSim.penRate(state: State): number
	return EconomyRules.rate(state.pen, state.levels.Feeder, BONUS)
end

-- Walks to the species chosen for the state's Speed, captures a beast with the mutation it rolls and
-- carries it home. False when the time runs out before it is delivered.
function BalanceSim.hunt(state: State): boolean
	local speed = state.speed
	local target = chooseTarget(state.plot.delivery.center, speed)
	local species = target.species
	BalanceSim.walkTo(state, target.point)
	state.now += Trip.CaptureHoldSeconds
	local mutation = SpawnRules.rollMutation(state.rng)
	local reduction = UpgradeRules.effect("SoftGrip", state.levels.SoftGrip)
	local bar = SleepRules.start(
		Trip.SleepMax,
		state.now,
		SleepRules.rateFor(species.sleepDrain, reduction)
	)
	local loaded = MovementRules.walkSpeed(speed) * MovementRules.loadFactor(speed, species.weight)
	walkAt(state, state.plot.delivery.center, loaded)
	-- A reach beast never turns restless on the way, so the walk home has no restless slowdown.
	local mood = SleepRules.stateOf(SleepRules.meterAt(bar, state.now))
	assert(mood == "Asleep", `the beast arrived {mood}: the simulation assumes it stays asleep`)
	if state.now > state.seconds then
		return false
	end
	table.insert(state.pen, { species = species.id, mutation = mutation })
	state.pending = EconomyRules.settle(state.pending, state.now, BalanceSim.penRate(state))
	BalanceSim.record(
		state,
		"delivered",
		if mutation then `{species.id} {mutation}` else species.id
	)
	return true
end

-- Walks to the plate and collects the whole coins on the pen. False when the time runs out first.
function BalanceSim.collect(state: State): boolean
	BalanceSim.walkTo(state, state.plot.plate.center)
	if state.now > state.seconds then
		return false
	end
	local whole, rest = EconomyRules.collect(state.pending, state.now)
	state.pending = rest
	if whole > 0 then
		state.coins += whole
		BalanceSim.record(state, "collected", `+{whole}`)
	end
	return true
end

-- The cheapest upgrade the balance pays for, never one that needs a cart, and its price.
local function cheapest(state: State): (UpgradeName?, number)
	local bestName: UpgradeName?, bestPrice = nil, math.huge
	for _, name in Economy.UpgradeNames do
		local level = state.levels[name]
		local input = { name = name, level = level, coins = state.coins, hasCart = false }
		local price = UpgradeRules.price(name, level)
		if UpgradeRules.canBuy(input) and price and price < bestPrice then
			bestName, bestPrice = name, price
		end
	end
	return bestName, bestPrice
end

-- Buys the cheapest upgrade the balance pays for, again and again while it can.
function BalanceSim.buyAll(state: State)
	local name, price = cheapest(state)
	while name do
		state.coins -= price
		state.levels[name] += 1
		-- Settling at the purchase makes what the pen made before count at the old rate (D65).
		state.pending = EconomyRules.settle(state.pending, state.now, BalanceSim.penRate(state))
		BalanceSim.record(state, "bought", `{name} {state.levels[name]}`)
		name, price = cheapest(state)
	end
end

-- A new player at the spawn of plot `options.plot`, with one generator seeded with `options.seed`
-- for every mutation, who plays until `options.seconds`.
function BalanceSim.newState(options: Options): State
	local plot = WorldLayout.plot(options.plot)
	return {
		now = 0,
		at = plot.spawn,
		coins = 0,
		speed = NEW_PLAYER_SPEED,
		pen = {},
		pending = { value = 0, at = 0, rate = 0 },
		levels = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		events = {},
		rng = Random.new(options.seed),
		plot = plot,
		seconds = options.seconds,
	}
end

-- Plays `options.seconds` seconds of a new player on plot `options.plot` from its spawn, with one
-- generator seeded with `options.seed` for every mutation, and returns what happened, in order.
function BalanceSim.run(options: Options): { Event }
	local state = BalanceSim.newState(options)
	while state.now < state.seconds do
		-- With the starting prices the pen fills only at its last level, when no upgrade without a
		-- cart is left to buy (docs/balance.md), so a full pen ends the run.
		local hasRoom = #state.pen < UpgradeRules.penCapacity(state.levels.Pen)
		if not (hasRoom and BalanceSim.hunt(state) and BalanceSim.collect(state)) then
			break
		end
		BalanceSim.buyAll(state)
	end
	return state.events
end

-- The second of the first purchase in `events`, or nil without one.
function BalanceSim.firstPurchaseAt(events: { Event }): number?
	for _, event in events do
		if event.kind == "bought" then
			return event.at
		end
	end
	return nil
end

return BalanceSim
