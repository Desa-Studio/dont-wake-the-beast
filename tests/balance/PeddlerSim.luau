--!strict
-- PeddlerSim: the simulated player who buys from the night peddler (spec 009, K) all they can pay and use, at
-- each of his visits, as soon as they come home while he is there: the most he can give.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Peddler = require(ReplicatedStorage.Shared.Config.Peddler)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local PeddlerTypes = require(ReplicatedStorage.Shared.Types.Peddler)
local SimState = require(script.Parent.SimState)

type Offer = PeddlerTypes.Offer
type State = SimState.State

-- What a look at his window takes.
local LOOK_SECONDS = 5

local PeddlerSim = {}

-- Whether the state's player brought a Rare, the last beast the tutorial asks for: before that he sells
-- nothing to them.
local function hasLearned(state: State): boolean
	for species in state.speciesAt do
		if BeastRegistry.get(species).rarity == "Rare" then
			return true
		end
	end
	return false
end

-- The place in the pen of the beast that gives the least, which a new one would take, and what that one gives;
-- nil and 0 with room for one more.
local function placeFor(state: State): (number?, number)
	if #state.pen < UpgradeRules.penCapacity(state.levels.Pen) then
		return nil, 0
	end
	local worst, least = nil :: number?, math.huge
	for index, entry in state.pen do
		local rate = EconomyRules.beastRate(entry)
		-- The one that sleeps in the Dream Bed is not for sale.
		if rate < least and entry.wakesAt == nil then
			worst, least = index, rate
		end
	end
	return worst, least
end

-- Puts `entry` in the pen, in the place of its worst beast when it is full, with what a new one pays (K-D04).
-- False, and nothing changes, when it would give no more than that one.
local function keep(state: State, entry: Economy.PenEntry): boolean
	local worst, least = placeFor(state)
	if EconomyRules.beastRate(entry) <= least then
		return false
	end
	local sold = if worst then table.remove(state.pen, worst) else nil
	if sold then
		state.coins += EconomyRules.sellValue(sold)
	end
	table.insert(state.pen, entry)
	state.pending = EconomyRules.settle(state.pending, state.now, SimState.penRate(state))
	local had, isNew = CollectionRules.note(state.formsHad, entry)
	if isNew then
		state.formsHad = had
		state.coins += CollectionRules.findCoins(entry.species, CollectionRules.formOf(entry))
	end
	return true
end

-- Gives the state's player what `offer` is; false when it is of no use to them.
local function give(state: State, offer: Offer): boolean
	if offer.goods == "Speed" then
		state.speed += offer.amount or 0
	elseif offer.goods == "Drink" then
		state.drinkUntil = math.max(state.drinkUntil, state.now) + Treadmill.DrinkSeconds
	elseif offer.species then
		return keep(state, {
			species = offer.species,
			mutation = offer.mutation,
			size = offer.size,
		})
	end
	return true
end

-- Goes to the peddler while he sells, once in each visit, with `rebirths` rebirths done, in a world where the
-- player does, and buys each offer they can pay.
function PeddlerSim.visit(state: State, rebirths: number)
	if not state.world.peddler or not hasLearned(state) then
		return
	end
	local moment = PeddlerRules.at(SimState.nightClock(state))
	if moment.phase ~= "Open" or moment.visit == state.peddlerVisit then
		return
	end
	state.peddlerVisit = moment.visit
	local offers = PeddlerRules.offers(moment.visit, {
		biome = state.world.biomes[#state.biomes + 1],
		penRate = SimState.penRate(state),
		treadmill = rebirths,
		speedPerSecond = TreadmillRules.gainPerSecond(rebirths, 1, false, false),
	})
	local stand = Peddler.At + Peddler.Circle
	SimState.walkTo(state, { x = stand.X, z = stand.Y })
	state.now += LOOK_SECONDS
	for _, offer in offers do
		if offer.price <= state.coins and give(state, offer) then
			state.coins -= offer.price
			SimState.record(state, "peddled", offer.goods)
		end
	end
end

return PeddlerSim
