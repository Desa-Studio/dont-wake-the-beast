--!strict
-- BalanceSim: a deterministic new player, built on the real rules and Config, that turns the pace
-- goal "the first upgrade within 3 minutes" into a test (task R001-T043). The player hunts
-- (HuntSim), collects on the plate and buys the cheapest upgrade it can pay. `run` plays a new
-- player who never trains, in Meadow and without a cart; ProgressSim reuses the steps with the
-- treadmill, the rebirths, the biomes and the carts (tasks R001-T056 and R001-T107).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local HuntSim = require(script.Parent.HuntSim)
local SimState = require(script.Parent.SimState)

type UpgradeName = Economy.UpgradeName
type State = SimState.State

export type Options = SimState.Options
export type Event = SimState.Event

-- The world of `run`: the biome a new player has, before sizes and rewards.
local FIRST_WORLD: SimState.World = table.freeze({
	biomes = table.freeze({ "Meadow" }) :: { string },
	carts = false,
	swaps = false,
	sizes = false,
	collects = false,
	rewards = false,
	finds = false,
	goals = false,
	nights = false,
})

local BalanceSim = {}

-- Walks to the plate and collects the whole coins on the pen. False when the time runs out first.
function BalanceSim.collect(state: State): boolean
	SimState.walkTo(state, state.plot.plate.center)
	if state.now > state.seconds then
		return false
	end
	local whole, rest = EconomyRules.collect(state.pending, state.now)
	state.pending = rest
	if whole > 0 then
		state.coins += whole
		SimState.record(state, "collected", `+{whole}`)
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
		state.pending = EconomyRules.settle(state.pending, state.now, SimState.penRate(state))
		SimState.record(state, "bought", `{name} {state.levels[name]}`)
		name, price = cheapest(state)
	end
end

-- Plays `options.seconds` seconds of a new player on plot `options.plot` from its spawn, with one
-- generator seeded with `options.seed` for every mutation, and returns what happened, in order.
function BalanceSim.run(options: Options): { Event }
	local state = SimState.new(options, FIRST_WORLD)
	while state.now < state.seconds do
		-- With the starting prices the pen fills only at its last level, when no upgrade without a
		-- cart is left to buy (docs/balance.md), so a full pen ends the run.
		local trip = HuntSim.nextTrip(state)
		if not (trip and HuntSim.hunt(state, trip) and BalanceSim.collect(state)) then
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
