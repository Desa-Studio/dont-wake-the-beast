--!strict
-- PenSim: how the simulated player of tests/balance puts a beast in its pen: what a full one sells, what a new species
-- or mutation pays and what a biome completed does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collection = require(ReplicatedStorage.Shared.Config.Collection)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local DreamSim = require(script.Parent.DreamSim)
local SimState = require(script.Parent.SimState)

type State = SimState.State

local PenSim = {}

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

-- Puts `entry`, a beast that wandered into the biome `stray`, if any, in the pen, which sells its worst one when it was
-- full, and notes it in the collection.
function PenSim.deliver(state: State, entry: Economy.PenEntry, stray: string?)
	local species = BeastRegistry.get(entry.species)
	table.insert(state.pen, entry)
	if #state.pen > UpgradeRules.penCapacity(state.levels.Pen) then
		sellWorst(state)
	end
	DreamSim.visit(state)
	state.pending = EconomyRules.settle(state.pending, state.now, SimState.penRate(state))
	state.speciesAt[species.id] = state.speciesAt[species.id] or state.now
	local biome = stray or species.biome
	state.firstHuntAt[biome] = state.firstHuntAt[biome] or state.now
	SimState.record(state, "delivered", nameOf(entry))
	find(state, entry)
	claim(state, species.biome)
end

return PenSim
