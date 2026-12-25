--!strict
-- HuntSim: one trip of the simulated player, built on the real rules and Config. It hunts in its
-- open biomes the species with the most coinsPerSecond whose indicator is reach for its Speed and
-- carries it home without bumps, mud, Sprint or Calm. With a cart it brings as many of it as fit
-- and as the map holds while the first one arrives asleep (decision D82). When it collects, a
-- species it never delivered goes first, as soon as it is reach. With the nights, what it catches rolls
-- its mutation with the factor of a Golden Moon, and it takes the stray of its farthest biome, alone in
-- the server as it is, once each time one comes, when it is reach and gives more than what it would hunt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Collection = require(ReplicatedStorage.Shared.Config.Collection)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local StarRules = require(ReplicatedStorage.Shared.Rules.StarRules)
local TripEndRules = require(ReplicatedStorage.Shared.Rules.TripEndRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local DreamSim = require(script.Parent.DreamSim)
local MotherSim = require(script.Parent.MotherSim)
local SimState = require(script.Parent.SimState)

type Point = WorldLayout.Point
type State = SimState.State

-- Where the simulated player hunts: the middle of a species' band, x = 0 (the card's choice), and
-- how many of the species the map holds.
type Target = {
	read species: Beast.Species,
	read point: Point,
	read count: number,
	-- The biome it wandered into, for a stray.
	read stray: string?,
}
-- One trip: how many beasts of its target the player brings, and the size of each that has one.
export type Trip = {
	read target: Target,
	read count: number,
	read sizes: { [number]: Beast.Size },
}

local HuntSim = {}

-- The band of `species` in its biome: its middle, at x = 0, and how many sleep in it.
local function targetOf(species: Beast.Species): Target
	local strip = WorldLayout.biome(species.biome)
	for _, band in Biomes[species.biome].Species do
		if band.species == species.id then
			local z = -(strip.start + (band.from + band.to) / 2 * strip.length)
			return { species = species, point = { x = 0, z = z }, count = band.count }
		end
	end
	error(`species "{species.id}" has no band in {species.biome}`)
end

-- What `count` beasts of `species`, with the sizes of `sizes`, weigh for the player: less in a cart
-- (CartRules.loadWeight).
local function loadOf(
	state: State,
	species: Beast.Species,
	count: number,
	sizes: { [number]: Beast.Size }
): number
	local weight = 0
	for index = 1, count do
		weight += SizeRules.weight(species.id, sizes[index])
	end
	return if state.slots > 0 then CartRules.loadWeight(weight) else weight
end

-- Whether the mark over a normal beast of `target` is reach for the state's player.
local function isReach(state: State, target: Target): boolean
	local species = target.species
	return MovementRules.indicator(
		state.speed,
		loadOf(state, species, 1, {}),
		species.sleepDrain,
		SimState.distance(target.point, state.plot.delivery.center)
	) == "reach"
end

-- The species with the most coinsPerSecond in the open biomes whose indicator from its band to the
-- delivery zone is reach for the state's player: of those it never delivered, when `missing`.
local function chooseTarget(state: State, missing: boolean): Target?
	local best: Target? = nil
	local available = state.world.biomes
	for _, biome in available do
		if not BiomeRules.isOpen(state.biomes, biome, available) then
			continue
		end
		-- Without the Legendary, which has no band: it appears on its own (decision D81).
		for _, species in CollectionRules.speciesOf(biome) do
			if missing and state.speciesAt[species.id] then
				continue
			end
			local target = targetOf(species)
			local better = best == nil or species.coinsPerSecond > best.species.coinsPerSecond
			if better and isReach(state, target) then
				best = target
			end
		end
	end
	return best
end

-- The stray that sleeps now in the farthest biome the state's player has open, or nil when there is none:
-- before its first night in the game, after a night that brings none, once it took the last one, or in the
-- last biome.
local function strayOf(state: State): Target?
	local available = state.world.biomes
	local host, from = available[1], available[2]
	for index, biome in available do
		if BiomeRules.isOpen(state.biomes, biome, available) then
			host, from = biome, available[index + 1]
		end
	end
	local night = SimState.lastDawn(state)
	if not state.world.nights or from == nil or night == nil or night == state.strayNight then
		return nil
	elseif not NightRules.bringsStray(night) then
		return nil
	end
	local strip = WorldLayout.biome(host)
	local along = (Night.StrayFrom + Night.StrayTo) / 2
	local point = { x = 0, z = -(strip.start + along * strip.length) }
	for _, species in CollectionRules.speciesOf(from) do
		if species.rarity == "Common" then
			return { species = species, point = point, count = 1, stray = host }
		end
	end
	return nil
end

-- Whether the first of `count` beasts of `target` with `sizes`, captured one after the other,
-- arrives asleep.
local function arrivesAsleep(
	state: State,
	target: Target,
	count: number,
	sizes: { [number]: Beast.Size }
): boolean
	local species = target.species
	local sleep = MovementRules.estimateSleep(
		state.speed,
		loadOf(state, species, count, sizes),
		species.sleepDrain,
		SimState.distance(target.point, state.plot.delivery.center)
	)
	local waiting = (count - 1) * Trip.CaptureHoldSeconds * species.sleepDrain
	return sleep - waiting > Trip.RestlessAt
end

-- How many beasts that give `coinsPerSecond` the pen takes: its free room and, when the player
-- swaps, one for each beast in it that gives less.
local function wanted(state: State, coinsPerSecond: number): number
	local count = UpgradeRules.penCapacity(state.levels.Pen) - #state.pen
	if state.world.swaps then
		for _, entry in state.pen do
			if EconomyRules.beastRate(entry) < coinsPerSecond then
				count += 1
			end
		end
	end
	return count
end

-- Rolls the size of each of `count` beasts of `target`. The player leaves a large one that would
-- not let the first arrive asleep, and takes a normal one.
local function rollSizes(state: State, target: Target, count: number): { [number]: Beast.Size }
	local sizes: { [number]: Beast.Size } = {}
	if not state.world.sizes then
		return sizes
	end
	for index = 1, count do
		local size = SizeRules.sizeFor(state.sizeRng:NextNumber())
		if size then
			sizes[index] = size
			if not arrivesAsleep(state, target, count, sizes) then
				sizes[index] = nil
			end
		end
	end
	return sizes
end

-- Whether a species the state's player never brought is reach now.
function HuntSim.hasNew(state: State): boolean
	return chooseTarget(state, true) ~= nil
end

-- The next trip of the player: a species its collection misses, when it collects and one is reach;
-- otherwise the species that gives the most and as many of it as the cart holds, the map has and
-- the pen takes while the first one arrives asleep. Nil when the pen wants none.
function HuntSim.nextTrip(state: State): Trip?
	local new = if state.world.collects then chooseTarget(state, true) else nil
	local target = new or chooseTarget(state, false)
	assert(target, "no species is reach from the delivery zone")
	local stray = strayOf(state)
	if stray and stray.species.coinsPerSecond > target.species.coinsPerSecond and new == nil then
		if isReach(state, stray) and wanted(state, stray.species.coinsPerSecond) > 0 then
			state.strayNight = SimState.lastDawn(state) or 0
			return { target = stray, count = 1, sizes = { "Small" } :: { [number]: Beast.Size } }
		end
	end
	local room = wanted(state, target.species.coinsPerSecond)
	-- A new species goes home even when the pen wants none: it is sold at the door.
	local count = math.min(math.max(state.slots, 1), target.count, if new then 1 else room)
	if count < 1 then
		return nil
	end
	while count > 1 and not arrivesAsleep(state, target, count, {}) do
		count -= 1
	end
	return { target = target, count = count, sizes = rollSizes(state, target, count) }
end

-- Sells the beast of the pen that gives the least.
local function sellWorst(state: State)
	local worst, worstRate = 1, math.huge
	for index, entry in state.pen do
		local rate = EconomyRules.beastRate(entry)
		-- The one that sleeps in the Dream Bed is not for sale.
		if rate < worstRate and entry.wakesAt == nil then
			worst, worstRate = index, rate
		end
	end
	local sold = table.remove(state.pen, worst)
	assert(sold, "a full pen has beasts")
	state.coins += EconomyRules.sellValue(sold)
	SimState.record(state, "sold", sold.species)
end

-- Collects the reward of `biome` once its species that are not Legendary were all delivered.
local function claim(state: State, biome: string)
	if not state.world.rewards or state.rewardAt[biome] then
		return
	end
	for _, species in CollectionRules.speciesOf(biome) do
		if not state.speciesAt[species.id] then
			return
		end
	end
	state.rewardAt[biome] = state.now
	state.coins += Collection.Rewards[biome]
	SimState.record(state, "reward", biome)
end

-- What the event of a delivery calls `entry`: its species, its mutation and its size.
local function nameOf(entry: Economy.PenEntry): string
	local name = entry.species
	if entry.mutation then
		name ..= ` {entry.mutation}`
	end
	return if entry.size then `{name} {entry.size}` else name
end

-- Notes `entry` and collects at once what a new species or mutation pays.
local function find(state: State, entry: Economy.PenEntry)
	local had, isNew = CollectionRules.note(state.formsHad, entry)
	if not isNew or not state.world.finds then
		return
	end
	state.formsHad = had
	local form = CollectionRules.formOf(entry)
	state.coins += CollectionRules.findCoins(entry.species, form)
	SimState.record(state, "find", `{entry.species} {form}`)
end

-- Puts `entry`, a beast of `target`, in the pen, which sells its worst one when it was full, and
-- notes it in the collection.
local function deliver(state: State, target: Target, entry: Economy.PenEntry)
	local species = target.species
	table.insert(state.pen, entry)
	if #state.pen > UpgradeRules.penCapacity(state.levels.Pen) then
		sellWorst(state)
	end
	DreamSim.visit(state)
	state.pending = EconomyRules.settle(state.pending, state.now, SimState.penRate(state))
	state.speciesAt[species.id] = state.speciesAt[species.id] or state.now
	local biome = target.stray or species.biome
	state.firstHuntAt[biome] = state.firstHuntAt[biome] or state.now
	SimState.record(state, "delivered", nameOf(entry))
	find(state, entry)
	claim(state, species.biome)
end

-- The mutation of the star that fell since the last trip, or nil without one: none comes in the tutorial.
local function starMade(state: State): Beast.Mutation?
	if not state.world.stars or state.now < state.starAt then
		return nil
	end
	state.starAt = StarRules.nextFall(state.now)
	return if SimState.hasLearned(state)
		then StarRules.mutationFor(state.starRng:NextNumber())
		else nil
end

-- The mutation of the beast of `target` the player takes, each one born with the chances of `factor`.
local function rollOf(state: State, target: Target, factor: number): Beast.Mutation?
	local best = SpawnRules.rollMutation(state.rng, factor)
	for _ = 2, if state.world.picks then target.count else 1 do
		local other = SpawnRules.rollMutation(state.rng, factor)
		if other and (best == nil or Mutations[other].Coins > Mutations[best].Coins) then
			best = other
		end
	end
	return best
end

-- Rolls the mutation of each beast of `trip`, the first of them taken at `tookAt`, sees to the mother that
-- ran after one and puts them all in the pen.
local function bringAll(state: State, trip: Trip, tookAt: number)
	local species, target = trip.target.species, trip.target
	local factor = if state.world.nights
		then NightRules.mutationFactor(SimState.nightClock(state), state.world.hour)
		else 1
	local isChased = false
	for index = 1, trip.count do
		local rolled = if target.stray then nil else rollOf(state, target, factor)
		local mutation = starMade(state) or rolled
		local entry = { species = species.id, mutation = mutation, size = trip.sizes[index] }
		isChased = isChased
			or MotherSim.meet(state, {
				entry = entry,
				biome = target.stray or species.biome,
				point = target.point,
				at = tookAt + (index - 1) * Trip.CaptureHoldSeconds,
				weight = loadOf(state, species, index, trip.sizes),
			})
		deliver(state, target, entry)
	end
end

-- Walks to the target of `trip`, captures its beasts one after the other, each with the mutation it
-- rolls, and carries them home. False when the time runs out before they are delivered.
function HuntSim.hunt(state: State, trip: Trip): boolean
	local species, home = trip.target.species, state.plot.delivery.center
	SimState.walkTo(state, trip.target.point)
	state.now += Trip.CaptureHoldSeconds
	local tookAt = state.now
	local reduction = UpgradeRules.effect("SoftGrip", state.levels.SoftGrip)
	-- The bar of the first beast, the lowest of the trip.
	local bar = SleepRules.start(
		Trip.SleepMax,
		state.now,
		SleepRules.rateFor(species.sleepDrain, reduction)
	)
	state.now += (trip.count - 1) * Trip.CaptureHoldSeconds
	local load = loadOf(state, species, trip.count, trip.sizes)
	local loaded = MovementRules.walkSpeed(state.speed)
		* MovementRules.loadFactor(state.speed, load)
	SimState.walkAt(state, home, loaded)
	-- A reach beast never turns restless on the way, so the walk home has no restless slowdown.
	local mood = SleepRules.stateOf(SleepRules.meterAt(bar, state.now))
	assert(mood == "Asleep", `the beast arrived {mood}: the simulation assumes it stays asleep`)
	if state.now > state.seconds then
		return false
	end
	if state.world.close then
		state.coins += TripEndRules.closeCoins({ species = species.id, size = trip.sizes[1] })
	end
	bringAll(state, trip, tookAt)
	return true
end

-- Goes to the target of `trip`, takes a beast and loses it half way home.
function HuntSim.lose(state: State, trip: Trip)
	local from, home = trip.target.point, state.plot.delivery.center
	SimState.walkTo(state, from)
	state.now += Trip.CaptureHoldSeconds
	local load = loadOf(state, trip.target.species, 1, {})
	local pace = MovementRules.walkSpeed(state.speed) * MovementRules.loadFactor(state.speed, load)
	SimState.walkAt(state, { x = (from.x + home.x) / 2, z = (from.z + home.z) / 2 }, pace)
end

return HuntSim
