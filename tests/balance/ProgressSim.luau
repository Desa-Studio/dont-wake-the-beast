--!strict
-- ProgressSim: BalanceSim's player with the treadmill and the rebirths, built on the real rules and
-- Config, that turns the pace goals "the first rebirth around minute 15, the second around 40, each
-- one longer" into tests (decision D73, task R001-T056). Each round the player hunts if the pen has
-- room, collects, and rebirths as soon as RebirthRules lets it; otherwise it buys every upgrade it
-- can and walks to its treadmill: with the coins of the next rebirth already there it trains until
-- the Speed it lacks and rebirths, and without them it trains `trainPerTrip` seconds. The pen makes
-- coins while it trains. It never buys an Energy Drink.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local BalanceSim = require(script.Parent.BalanceSim)

export type Options = {
	read seed: number,
	read plot: number,
	read seconds: number,
	read trainPerTrip: number,
}
export type Event = BalanceSim.Event

type Sim = {
	read state: BalanceSim.State,
	rebirths: number,
	read trainPerTrip: number,
}

-- No ladder step and no VIP before sprint 6, and the simulated player buys no Energy Drink.
local LADDER = 1
local VIP = false
local DRINK = false
-- A Training with no Energy Drink: its boost ended before the run began.
local NO_DRINK_UNTIL = 0

local ProgressSim = {}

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
	local reborn = RebirthRules.apply(profile, state.now)
	state.speed, state.coins, sim.rebirths = reborn.speed, reborn.coins, reborn.rebirths
	-- Reason: the upgrade levels are read by name.
	local levels = (reborn.upgrades :: any) :: { [string]: number }
	for _, name in Economy.UpgradeNames do
		state.levels[name] = levels[name]
	end
	state.pending = { value = reborn.uncollected, at = state.now, rate = BalanceSim.penRate(state) }
	BalanceSim.record(state, "rebirth", `{sim.rebirths}`)
	return true
end

-- Walks to the treadmill and trains `seconds` seconds, or until the run ends, at the treadmill
-- level of the rebirths done. False when the run ends first.
local function train(sim: Sim, seconds: number): boolean
	local state = sim.state
	BalanceSim.walkTo(state, state.plot.treadmill)
	local training = {
		speed = state.speed,
		at = state.now,
		rate = TreadmillRules.gainPerSecond(sim.rebirths, LADDER, VIP, DRINK),
		boostedUntil = NO_DRINK_UNTIL,
	}
	local stop = math.min(state.now + seconds, state.seconds)
	state.speed = TreadmillRules.speedAt(training, stop)
	state.now = stop
	BalanceSim.record(state, "trained", `Speed {state.speed}`)
	return state.now < state.seconds
end

-- The whole ticks of training from `speed` to `goal` at `sim`'s treadmill level.
local function secondsTo(sim: Sim, goal: number): number
	local rate = TreadmillRules.gainPerSecond(sim.rebirths, LADDER, VIP, DRINK)
	local tick = Treadmill.TickSeconds
	return math.ceil((goal - sim.state.speed) / rate / tick) * tick
end

-- After buying: trains until the next rebirth's Speed and rebirths when its coins are already
-- there, or trains `trainPerTrip` seconds. False when the run ends.
local function trainAfterTrip(sim: Sim): boolean
	local state, step = sim.state, RebirthRules.next(sim.rebirths)
	if step and state.coins >= step.Coins and state.speed < step.Speed then
		if not (train(sim, secondsTo(sim, step.Speed)) and BalanceSim.collect(state)) then
			return false
		end
		tryRebirth(sim)
		return true
	end
	return train(sim, sim.trainPerTrip)
end

-- One round of the policy. False when the run ends.
local function round(sim: Sim): boolean
	local state = sim.state
	local hasRoom = #state.pen < UpgradeRules.penCapacity(state.levels.Pen)
	if hasRoom and not BalanceSim.hunt(state) then
		return false
	end
	if not BalanceSim.collect(state) then
		return false
	end
	if tryRebirth(sim) then
		return true
	end
	BalanceSim.buyAll(state)
	return trainAfterTrip(sim)
end

-- Plays `options.seconds` seconds of an active player on plot `options.plot` from its spawn, with
-- one generator seeded with `options.seed` for every mutation, and returns what happened, in order.
function ProgressSim.run(options: Options): { Event }
	local sim: Sim = {
		state = BalanceSim.newState({
			seed = options.seed,
			plot = options.plot,
			seconds = options.seconds,
		}),
		rebirths = 0,
		trainPerTrip = options.trainPerTrip,
	}
	while sim.state.now < sim.state.seconds do
		if not round(sim) then
			break
		end
	end
	return sim.state.events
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
