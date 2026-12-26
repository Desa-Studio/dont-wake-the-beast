--!strict
-- ProgressSim: BalanceSim's player with the treadmill, the rebirths, the biomes and the carts, built
-- on the real rules and Config, that turns the pace goals into tests: the first rebirth around
-- minute 15, the second around 40, each one longer, Swamp between the first and the second, Canyon
-- between the third and the fourth, Frost between the fifth and the sixth and Volcano between the
-- seventh and the eighth (decisions D73 and D82, and D52 of spec 003).
-- Each round the player hunts if the pen wants a beast, collects, and rebirths as soon as
-- RebirthRules lets it; otherwise it buys the next biome if it can pay it, then every upgrade it
-- can, and walks to its treadmill: with the coins of the next rebirth already there it trains until
-- the Speed it lacks and rebirths, and without them it trains `trainPerTrip` seconds. The pen makes
-- coins while it trains. It never buys an Energy Drink.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TripEnd = require(ReplicatedStorage.Shared.Config.TripEnd)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local TripEndRules = require(ReplicatedStorage.Shared.Rules.TripEndRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local BalanceSim = require(script.Parent.BalanceSim)
local GoalSim = require(script.Parent.GoalSim)
local HuntSim = require(script.Parent.HuntSim)
local PeddlerSim = require(script.Parent.PeddlerSim)
local SimExtras = require(script.Parent.SimExtras)
local SimState = require(script.Parent.SimState)

export type Options = {
	read seed: number,
	read plot: number,
	read seconds: number,
	read trainPerTrip: number,
	-- The whole game of Config when nil.
	read world: SimState.World?,
	-- The coins somebody gives the player as each rebirth starts, by the rebirths done; none when nil.
	read gift: ((rebirths: number) -> number)?,
}
export type Event = SimState.Event
-- What the player had when it left for a trip: the biome it went to, its Speed, its upgrades and the
-- slots of its cart.
export type Outing = {
	read at: number,
	read biome: string,
	read speed: number,
	read levels: { [Economy.UpgradeName]: number },
	read slots: number,
}
-- What happened, in order, when each biome was bought, when its first beast was delivered and when
-- its reward was collected, what the player had on every trip, and the coins per second of its pen
-- and the coins it had when it did each rebirth, which takes them.
export type Run = {
	read events: { Event },
	read biomeAt: { [string]: number },
	read firstHuntAt: { [string]: number },
	read rewardAt: { [string]: number },
	read outings: { Outing },
	read rates: { number },
	read purses: { number },
}

type Sim = {
	read state: SimState.State,
	rebirths: number,
	read trainPerTrip: number,
	biomeAt: { [string]: number },
	outings: { Outing },
	rates: { number },
	purses: { number },
	read gift: ((rebirths: number) -> number)?,
	-- For how many rebirths the gift came.
	gifted: number,
	-- When the player was last comforted for a beast it lost.
	comfortedAt: number,
}

-- How long a player who seeks trains at most before it looks at its pen, its coins and the plaza.
local LOOK_SECONDS = 300
-- What who obeys takes to read each goal and to turn to it.
local READ_SECONDS = 5

local ProgressSim = {}

-- The game of sprint 4, with the policy of D73: Meadow alone, no carts and a full pen that stays.
ProgressSim.SPRINT_4 = table.freeze({
	biomes = table.freeze({ "Meadow" }),
	carts = false,
	swaps = false,
	sizes = false,
	collects = false,
	rewards = false,
	finds = false,
	goals = false,
	nights = false,
}) :: SimState.World
-- The game of sprint 5, with the policy of D82: its three biomes and the carts, before sizes and rewards.
ProgressSim.SPRINT_5 = table.freeze({
	biomes = table.freeze({ "Meadow", "Swamp", "Canyon" }),
	carts = true,
	swaps = true,
	sizes = false,
	collects = false,
	rewards = false,
	finds = false,
	goals = false,
	nights = false,
}) :: SimState.World
-- The whole game: a player who also goes for its collection and collects its rewards and its goals.
ProgressSim.FULL = table.freeze({
	biomes = table.freeze(WorldLayout.biomes()),
	carts = true,
	swaps = true,
	sizes = true,
	collects = true,
	rewards = true,
	finds = true,
	goals = true,
	errands = true,
	nights = true,
}) :: SimState.World

-- The profile RebirthRules reads: the template with the simulation's Speed, coins, upgrades and
-- rebirths.
local function profileOf(sim: Sim): Profile.Profile
	local profile = ProfileRules.template()
	profile.speed = sim.state.speed
	profile.coins = sim.state.coins
	profile.rebirths = sim.rebirths
	-- Reason: the upgrade levels are written by name.
	local levels = (profile.upgrades :: any) :: { [string]: number }
	for _, name in Economy.UpgradeNames do
		levels[name] = sim.state.levels[name]
	end
	return profile
end

-- Rebirths when RebirthRules lets the player: what it resets comes from RebirthRules.apply, and the
-- pen starts again from 0 at the rate of the upgrades left. False when it cannot rebirth.
local function tryRebirth(sim: Sim): boolean
	local state, profile = sim.state, profileOf(sim)
	if not RebirthRules.canRebirth(profile) then
		return false
	end
	table.insert(sim.rates, SimState.penRate(state))
	table.insert(sim.purses, state.coins)
	local reborn = RebirthRules.apply(profile, state.now)
	state.speed, state.coins, sim.rebirths = reborn.speed, reborn.coins, reborn.rebirths
	-- Reason: the upgrade levels are read by name.
	local levels = (reborn.upgrades :: any) :: { [string]: number }
	for _, name in Economy.UpgradeNames do
		state.levels[name] = levels[name]
	end
	local cart = CartRules.cartFor(RebirthRules.cartsFor(sim.rebirths))
	state.slots = if state.world.carts and cart then cart.Slots else 0
	state.pending = { value = reborn.uncollected, at = state.now, rate = SimState.penRate(state) }
	SimState.record(state, "rebirth", `{sim.rebirths}`)
	return true
end

-- Buys the next biomes while the balance pays for them.
local function buyBiomes(sim: Sim)
	local state = sim.state
	for _, name in state.world.biomes do
		if BiomeRules.canBuy(state.biomes, name, state.coins, state.world.biomes) then
			state.coins -= BiomeRules.priceOf(name) :: number
			table.insert(state.biomes, name)
			sim.biomeAt[name] = state.now
			SimState.record(state, "biome", name)
		end
	end
end

-- Walks to the treadmill and trains `seconds` seconds, or until the run ends, at the treadmill
-- level of the rebirths done. False when the run ends first.
local function train(sim: Sim, seconds: number): boolean
	local state = sim.state
	SimState.walkTo(state, state.plot.runner)
	local training = {
		speed = state.speed,
		at = state.now,
		rate = SimExtras.trainRate(sim.state, sim.rebirths),
		boostedUntil = state.drinkUntil,
	}
	local stop = math.min(state.now + seconds, state.seconds)
	state.speed = TreadmillRules.speedAt(training, stop)
	state.now = stop
	SimState.record(state, "trained", `Speed {state.speed}`)
	return state.now < state.seconds
end

-- Trains towards `goal` of Speed as somebody who looks around does: until it has it, or gets off, and returns
-- false, as soon as a species it never brought is reach, or after LOOK_SECONDS to see to the rest.
local function seek(sim: Sim, goal: number): boolean
	local state = sim.state
	local looksAt = state.now + LOOK_SECONDS
	while state.speed < goal do
		if state.now >= looksAt then
			return false
		end
		local left = SimExtras.secondsTo(state, sim.rebirths, goal)
		if not train(sim, math.min(left, sim.trainPerTrip)) then
			return false
		elseif state.speed < goal and HuntSim.hasNew(state) then
			return false
		end
	end
	return true
end

-- After buying: trains until the next rebirth's Speed and rebirths when its coins are already
-- there, or trains `trainPerTrip` seconds. False when the run ends.
local function trainAfterTrip(sim: Sim): boolean
	local state, step = sim.state, RebirthRules.next(sim.rebirths)
	if step and state.coins >= step.Coins and state.speed < step.Speed then
		if state.world.seeks and not seek(sim, step.Speed) then
			return state.now < state.seconds
		end
		if
			not (
				train(sim, SimExtras.secondsTo(state, sim.rebirths, step.Speed))
				and BalanceSim.collect(state)
			)
		then
			return false
		end
		-- Before, as the rebirth takes the coins.
		SimExtras.help(state)
		tryRebirth(sim)
		return true
	end
	return train(sim, sim.trainPerTrip)
end

-- Keeps what the player has as it leaves for `trip`.
local function noteOuting(sim: Sim, trip: HuntSim.Trip)
	local state = sim.state
	table.insert(sim.outings, {
		at = state.now,
		biome = trip.target.stray or trip.target.species.biome,
		speed = state.speed,
		levels = table.clone(state.levels),
		slots = state.slots,
	})
end

-- Has the player fail the trip it was about to make first, when this is one of those its world loses.
local function maybeLose(sim: Sim, trip: HuntSim.Trip)
	local state, every = sim.state, sim.state.world.losesEvery
	if every == nil or #sim.outings % every ~= 0 then
		return
	end
	HuntSim.lose(state, trip)
	if state.world.comforts and state.now - sim.comfortedAt >= TripEnd.ComfortAgainSeconds then
		sim.comfortedAt = state.now
		state.speed += TripEndRules.comfort(sim.rebirths)
	end
end

-- Does what the line of goals asks for up to the first rebirth: goes for the beast laid near or trains for a stretch,
-- and nothing more. nil for a player who does not obey or for a goal that any round does.
local function obey(sim: Sim): boolean?
	local state = sim.state
	if not state.world.obeys or sim.rebirths > 0 or not SimState.hasLearned(state) then
		return nil
	end
	local goal = GoalSim.next(state, sim.rebirths)
	if goal.Lay then
		HuntSim.fetch(state, goal.Lay)
	elseif goal.Kind == "speed" then
		train(sim, SimExtras.secondsTo(state, sim.rebirths, goal.Need))
	elseif goal.Kind ~= "rebirths" then
		return nil
	end
	state.now += READ_SECONDS
	if state.now >= state.seconds or not BalanceSim.collect(state) then
		return false
	end
	GoalSim.claim(state, sim.rebirths)
	BalanceSim.buyAll(state)
	if goal.Kind == "rebirths" and not tryRebirth(sim) then
		return train(sim, sim.trainPerTrip)
	end
	return true
end

-- One round of the policy. False when the run ends.
local function round(sim: Sim): boolean
	local state = sim.state
	if sim.gift and sim.gifted == sim.rebirths then
		state.coins += sim.gift(sim.rebirths)
		sim.gifted += 1
	end
	local obeyed = obey(sim)
	if obeyed ~= nil then
		return obeyed
	end
	local trip = HuntSim.nextTrip(state)
	if trip then
		noteOuting(sim, trip)
		maybeLose(sim, trip)
		if not HuntSim.hunt(state, trip) then
			return false
		end
	end
	if not BalanceSim.collect(state) then
		return false
	end
	GoalSim.claim(state, sim.rebirths)
	GoalSim.calmGiant(state)
	SimExtras.help(sim.state)
	PeddlerSim.visit(sim.state, sim.rebirths)
	if tryRebirth(sim) then
		return true
	end
	buyBiomes(sim)
	BalanceSim.buyAll(state)
	return trainAfterTrip(sim)
end

-- Plays `options.seconds` seconds of an active player on plot `options.plot` from its spawn, with
-- one generator seeded with `options.seed` for every mutation, and returns what happened, in order.
function ProgressSim.run(options: Options): Run
	local player = { seed = options.seed, plot = options.plot, seconds = options.seconds }
	local sim: Sim = {
		state = SimState.new(player, options.world or ProgressSim.FULL),
		rebirths = 0,
		trainPerTrip = options.trainPerTrip,
		biomeAt = {},
		outings = {},
		rates = {},
		purses = {},
		gift = options.gift,
		gifted = 0,
		comfortedAt = -math.huge,
	}
	while sim.state.now < sim.state.seconds do
		if not round(sim) then
			break
		end
	end
	return {
		events = sim.state.events,
		biomeAt = sim.biomeAt,
		firstHuntAt = sim.state.firstHuntAt,
		rewardAt = sim.state.rewardAt,
		outings = sim.outings,
		rates = sim.rates,
		purses = sim.purses,
	}
end

-- How long each rebirth in `events` took, in order.
function ProgressSim.lengthsOf(events: { Event }): { number }
	local lengths, last = {}, 0
	for _, at in ProgressSim.rebirthsAt(events) do
		table.insert(lengths, at - last)
		last = at
	end
	return lengths
end

-- The second of each rebirth in `events`, in order.
function ProgressSim.rebirthsAt(events: { Event }): { number }
	local times = {}
	for _, event in events do
		if event.kind == "rebirth" then
			table.insert(times, event.at)
		end
	end
	return times
end

return ProgressSim
