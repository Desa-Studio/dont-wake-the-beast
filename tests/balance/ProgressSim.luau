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

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local TripEnd = require(ReplicatedStorage.Shared.Config.TripEnd)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local TripEndRules = require(ReplicatedStorage.Shared.Rules.TripEndRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local BalanceSim = require(script.Parent.BalanceSim)
local HuntSim = require(script.Parent.HuntSim)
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
-- when it did each rebirth.
export type Run = {
	read events: { Event },
	read biomeAt: { [string]: number },
	read firstHuntAt: { [string]: number },
	read rewardAt: { [string]: number },
	read outings: { Outing },
	read rates: { number },
}

type Sim = {
	read state: SimState.State,
	rebirths: number,
	read trainPerTrip: number,
	biomeAt: { [string]: number },
	outings: { Outing },
	rates: { number },
	read gift: ((rebirths: number) -> number)?,
	-- For how many rebirths the gift came.
	gifted: number,
	-- When the player was last comforted for a beast it lost.
	comfortedAt: number,
}

-- The simulated player buys nothing: no ladder step, no VIP and no Energy Drink.
local LADDER = 1
local VIP = false
local DRINK = false
-- A Training with no Energy Drink: its boost ended before the run began.
local NO_DRINK_UNTIL = 0
-- What an errand takes a quick player: two or three trips with a cart.
local ERRAND_SECONDS = 180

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

-- What the player has for the goals.
local function factsOf(sim: Sim): Goal.Facts
	local state = sim.state
	local collection: Collection.Obtained = {}
	for species in state.speciesAt do
		collection[species] = state.formsHad[species] or { Normal = true }
	end
	local biomes = { state.world.biomes[1] }
	table.move(state.biomes, 1, #state.biomes, 2, biomes)
	return {
		beasts = #state.pen,
		speed = state.speed,
		rebirths = sim.rebirths,
		-- Reason: the simulation keeps the levels by name.
		upgrades = state.levels :: any,
		biomes = biomes,
		collection = collection,
		coins = state.coins,
		penSpace = UpgradeRules.penCapacity(state.levels.Pen),
		giant = state.giantTurn > 0,
	}
end

-- Has the player done with the errand in course ERRAND_SECONDS after the last one. It takes them nothing: so
-- the errands give here more than they can.
local function doErrand(state: SimState.State)
	if state.goalsDone < Goals.ErrandsFrom then
		state.errandAt = state.now
	elseif state.now - state.errandAt >= ERRAND_SECONDS then
		state.tally.count = GoalRules.errand(state.tally.errands).Need
	end
end

-- Collects every goal that is met and, in a world with them, every errand, as the player passes by.
local function claimGoals(sim: Sim)
	local state = sim.state
	if not state.world.goals then
		return
	end
	doErrand(state)
	local facts, tally = factsOf(sim), state.tally
	while true do
		local step = GoalRules.next(state.goalsDone, tally, facts)
		local isPast = step.number > #Goals.List
		if not step.isMet or (isPast and not state.world.errands) then
			break
		end
		state.coins += GoalRules.reward(SimState.penRate(state), step.goal)
		if step.goal.Kind == "errand" then
			tally.errands += 1
			tally.count = 0
			state.errandAt = state.now
		elseif isPast then
			tally.big[step.goal.Id] = true
		else
			state.goalsDone += 1
		end
		SimState.record(state, "goal", step.goal.Id)
	end
end

-- Leaves what it does for the giant that wakes up, however late, calms it alone from its nearest light and
-- is paid: all that a giant can give, and the time it takes. Those that everybody reaches take turns.
local function calmGiant(sim: Sim)
	local state = sim.state
	if state.now < state.giantAt then
		return
	end
	local newcomer = { biomes = { "Meadow" }, walkSpeed = 0 }
	local name = GiantRules.pick(state.giantTurn, { newcomer })
	local spot = GiantRules.nearestSpot(name, Vector3.new(state.at.x, 0, state.at.z))
	SimState.walkTo(state, { x = spot.X, z = spot.Y })
	state.now += GiantRules.goalFor(1)
	state.coins += GiantRules.reward(SimState.penRate(state))
	state.giantAt += GiantRules.every
	state.giantTurn += 1
	SimState.record(state, "giant", name)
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
		rate = TreadmillRules.gainPerSecond(sim.rebirths, LADDER, VIP, DRINK),
		boostedUntil = NO_DRINK_UNTIL,
	}
	local stop = math.min(state.now + seconds, state.seconds)
	state.speed = TreadmillRules.speedAt(training, stop)
	state.now = stop
	SimState.record(state, "trained", `Speed {state.speed}`)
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

-- One round of the policy. False when the run ends.
local function round(sim: Sim): boolean
	local state = sim.state
	if sim.gift and sim.gifted == sim.rebirths then
		state.coins += sim.gift(sim.rebirths)
		sim.gifted += 1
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
	claimGoals(sim)
	calmGiant(sim)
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
