--!strict
-- BalanceSim: a deterministic new player, built on the real rules and Config, that turns the pace
-- goal "the first upgrade within 3 minutes" into a test (task R001-T043). The player walks with the
-- Speed of its state, hunts in its open biomes the species with the most coinsPerSecond whose
-- indicator is reach for that Speed, carries it home without bumps, mud, Sprint or Calm, collects
-- on the plate and buys the cheapest upgrade it can pay. With a cart it brings as many as fit while
-- the first one arrives asleep (decision D82). `run` plays a new player who never trains, in Meadow
-- and without a cart; ProgressSim reuses the steps with the treadmill, the rebirths, the biomes and
-- the carts (tasks R001-T056 and R001-T107).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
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
export type EventKind =
	"delivered"
	| "sold"
	| "collected"
	| "bought"
	| "biome"
	| "trained"
	| "rebirth"
export type Event = {
	read at: number,
	read kind: EventKind,
	read detail: string,
	read coins: number,
}

-- Where the simulated player hunts: the middle of a species' band, x = 0 (the card's choice).
type Target = { read species: Beast.Species, read point: Point }
-- One trip: how many beasts of its target the player brings.
export type Trip = { read target: Target, read count: number }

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
	-- The biomes bought, and those the world has, in order (BiomeRules).
	biomes: { string },
	read available: { string },
	-- The slots of the cart; 0 without one, when the player carries one beast in its arms.
	slots: number,
	-- Whether a full pen sells its worst beast for a better one (decision D66).
	read swaps: boolean,
	-- When the first beast of each biome was delivered.
	firstHuntAt: { [string]: number },
	events: { Event },
	read rng: Random,
	read plot: WorldLayout.Plot,
	read seconds: number,
}

-- The world of `run`: the biome a new player has.
local FIRST_BIOME = "Meadow"
-- No passes before sprint 6.
local BONUS = 1
-- The Speed of the player of `run`, who never trains: that of a new player (R001-T052).
local NEW_PLAYER_SPEED = 0

local BalanceSim = {}

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- The middle of the band of `species` in its biome, at x = 0.
local function bandCenter(species: Beast.Species): Point
	local strip = WorldLayout.biome(species.biome)
	for _, band in Biomes[species.biome].Species do
		if band.species == species.id then
			return { x = 0, z = -(strip.start + (band.from + band.to) / 2 * strip.length) }
		end
	end
	error(`species "{species.id}" has no band in {species.biome}`)
end

-- What `count` beasts of `species` weigh for the player: less in a cart (CartRules.loadWeight).
local function loadOf(state: State, species: Beast.Species, count: number): number
	local weight = species.weight * count
	return if state.slots > 0 then CartRules.loadWeight(weight) else weight
end

-- The species with the most coinsPerSecond in the open biomes whose indicator from its band to the
-- delivery zone is reach for the state's player.
local function chooseTarget(state: State): Target
	local best: Target? = nil
	for _, biome in state.available do
		if not BiomeRules.isOpen(state.biomes, biome, state.available) then
			continue
		end
		for _, species in BeastRegistry.inBiome(biome) do
			if species.rarity == "Legendary" then
				continue -- no band: it appears on its own (decision D81)
			end
			local point = bandCenter(species)
			local mark = MovementRules.indicator(
				state.speed,
				loadOf(state, species, 1),
				species.sleepDrain,
				distance(point, state.plot.delivery.center)
			)
			local better = best == nil or species.coinsPerSecond > best.species.coinsPerSecond
			if mark == "reach" and better then
				best = { species = species, point = point }
			end
		end
	end
	assert(best, "no species is reach from the delivery zone")
	return best
end

-- Whether the first of `count` beasts of `target`, captured one after the other, arrives asleep.
local function arrivesAsleep(state: State, target: Target, count: number): boolean
	local species = target.species
	local sleep = MovementRules.estimateSleep(
		state.speed,
		loadOf(state, species, count),
		species.sleepDrain,
		distance(target.point, state.plot.delivery.center)
	)
	local waiting = (count - 1) * Trip.CaptureHoldSeconds * species.sleepDrain
	return sleep - waiting > Trip.RestlessAt
end

-- How many beasts that give `coinsPerSecond` the pen takes: its free room and, when the player
-- swaps, one for each beast in it that gives less.
local function wanted(state: State, coinsPerSecond: number): number
	local count = UpgradeRules.penCapacity(state.levels.Pen) - #state.pen
	if state.swaps then
		for _, entry in state.pen do
			if EconomyRules.beastRate(entry) < coinsPerSecond then
				count += 1
			end
		end
	end
	return count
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

-- The next trip of the player: the species that gives the most and as many of it as the cart holds
-- and the pen takes while the first one arrives asleep. Nil when the pen wants none.
function BalanceSim.nextTrip(state: State): Trip?
	local target = chooseTarget(state)
	local count = math.min(math.max(state.slots, 1), wanted(state, target.species.coinsPerSecond))
	if count < 1 then
		return nil
	end
	while count > 1 and not arrivesAsleep(state, target, count) do
		count -= 1
	end
	return { target = target, count = count }
end

-- Sells the beast of the pen that gives the least.
local function sellWorst(state: State)
	local worst, worstRate = 1, math.huge
	for index, entry in state.pen do
		local rate = EconomyRules.beastRate(entry)
		if rate < worstRate then
			worst, worstRate = index, rate
		end
	end
	local sold = table.remove(state.pen, worst)
	assert(sold, "a full pen has beasts")
	state.coins += EconomyRules.sellValue(sold)
	BalanceSim.record(state, "sold", sold.species)
end

-- Puts one beast of `species` with `mutation` in the pen, which sells its worst one when full.
local function deliver(state: State, species: Beast.Species, mutation: Beast.Mutation?)
	if #state.pen >= UpgradeRules.penCapacity(state.levels.Pen) then
		sellWorst(state)
	end
	table.insert(state.pen, { species = species.id, mutation = mutation })
	state.pending = EconomyRules.settle(state.pending, state.now, BalanceSim.penRate(state))
	state.firstHuntAt[species.biome] = state.firstHuntAt[species.biome] or state.now
	BalanceSim.record(
		state,
		"delivered",
		if mutation then `{species.id} {mutation}` else species.id
	)
end

-- Walks to the target of `trip`, captures its beasts one after the other, each with the mutation it
-- rolls, and carries them home. False when the time runs out before they are delivered.
function BalanceSim.hunt(state: State, trip: Trip): boolean
	local species, home = trip.target.species, state.plot.delivery.center
	BalanceSim.walkTo(state, trip.target.point)
	state.now += Trip.CaptureHoldSeconds
	local reduction = UpgradeRules.effect("SoftGrip", state.levels.SoftGrip)
	-- The bar of the first beast, the lowest of the trip.
	local bar = SleepRules.start(
		Trip.SleepMax,
		state.now,
		SleepRules.rateFor(species.sleepDrain, reduction)
	)
	state.now += (trip.count - 1) * Trip.CaptureHoldSeconds
	local loaded = MovementRules.walkSpeed(state.speed)
		* MovementRules.loadFactor(state.speed, loadOf(state, species, trip.count))
	walkAt(state, home, loaded)
	-- A reach beast never turns restless on the way, so the walk home has no restless slowdown.
	local mood = SleepRules.stateOf(SleepRules.meterAt(bar, state.now))
	assert(mood == "Asleep", `the beast arrived {mood}: the simulation assumes it stays asleep`)
	if state.now > state.seconds then
		return false
	end
	for _ = 1, trip.count do
		deliver(state, species, SpawnRules.rollMutation(state.rng))
	end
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

-- The cheapest upgrade the balance pays for, one that needs a cart only with a cart, and its price.
local function cheapest(state: State): (UpgradeName?, number)
	local bestName: UpgradeName?, bestPrice = nil, math.huge
	for _, name in Economy.UpgradeNames do
		local level = state.levels[name]
		local input = { name = name, level = level, coins = state.coins, hasCart = state.slots > 0 }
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
-- for every mutation, who plays until `options.seconds` in a world with the biomes `available` and,
-- when it `swaps`, sells the worst beast of a full pen for a better one.
function BalanceSim.newState(options: Options, available: { string }, swaps: boolean): State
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
		available = available,
		slots = 0,
		swaps = swaps,
		firstHuntAt = {},
		events = {},
		rng = Random.new(options.seed),
		plot = plot,
		seconds = options.seconds,
	}
end

-- Plays `options.seconds` seconds of a new player on plot `options.plot` from its spawn, with one
-- generator seeded with `options.seed` for every mutation, and returns what happened, in order.
function BalanceSim.run(options: Options): { Event }
	local state = BalanceSim.newState(options, { FIRST_BIOME }, false)
	while state.now < state.seconds do
		-- With the starting prices the pen fills only at its last level, when no upgrade without a
		-- cart is left to buy (docs/balance.md), so a full pen ends the run.
		local trip = BalanceSim.nextTrip(state)
		if not (trip and BalanceSim.hunt(state, trip) and BalanceSim.collect(state)) then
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
