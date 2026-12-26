--!strict
-- GoalSim: the goals and the errands the simulated player of tests/balance collects as it passes by, and the
-- giants it calms.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local ErrandSim = require(script.Parent.ErrandSim)
local PenSim = require(script.Parent.PenSim)
local SimState = require(script.Parent.SimState)

type State = SimState.State

local GoalSim = {}

-- What the player has for the goals.
local function factsOf(state: State, rebirths: number): Goal.Facts
	local collection: Collection.Obtained = {}
	for species in state.speciesAt do
		collection[species] = state.formsHad[species] or { Normal = true }
	end
	local biomes = { state.world.biomes[1] }
	table.move(state.biomes, 1, #state.biomes, 2, biomes)
	return {
		beasts = #state.pen,
		speed = state.speed,
		rebirths = rebirths,
		-- Reason: the simulation keeps the levels by name.
		upgrades = state.levels :: any,
		biomes = biomes,
		collection = collection,
		coins = state.coins,
		penSpace = UpgradeRules.penCapacity(state.levels.Pen),
		giant = state.giantTurn > 0,
		-- It buys no drink, whose goal gives back half of it, and plays alone: there is nobody to help.
		drank = nil,
		helped = false,
	}
end

-- The beast that came home last is the one that `goal` lays near, with what a new one pays. Whom a star called went
-- for that one as well.
local function bring(state: State, goal: Goal.Goal)
	local lay = goal.Lay
	if lay == nil or #state.pen == 0 then
		return
	end
	local entry = { species = lay.Species, mutation = lay.Mutation, size = lay.Size }
	if state.isStarred then
		PenSim.deliver(state, entry)
		state.seen = #state.events
		return
	end
	state.pen[#state.pen] = entry
	state.pending = EconomyRules.settle(state.pending, state.now, SimState.penRate(state))
	local had, isNew = CollectionRules.note(state.formsHad, entry)
	if isNew and state.world.finds then
		state.formsHad = had
		state.coins += CollectionRules.findCoins(entry.species, CollectionRules.formOf(entry))
	end
end

-- Counts for the trip between two goals of the list a beast that came home since the last time.
local function countTrip(state: State, rebirths: number)
	local goal = GoalRules.between(state.goalsDone, state.tally, rebirths)
	local came = false
	for index = state.seen + 1, #state.events do
		came = came or state.events[index].kind == "delivered"
	end
	state.seen = #state.events
	if goal and goal.Task == "bring" and came then
		state.tally.count = goal.Need
		bring(state, goal)
	end
	state.isStarred = false
end

-- The goal that the line of who did `rebirths` asks for now.
function GoalSim.next(state: State, rebirths: number): Goal.Goal
	return GoalRules.next(state.goalsDone, state.tally, factsOf(state, rebirths)).goal
end

-- Collects every goal that is met and, in a world with them, every errand, as the player passes by.
function GoalSim.claim(state: State, rebirths: number)
	if not state.world.goals then
		return
	end
	ErrandSim.step(state)
	countTrip(state, rebirths)
	local facts, tally = factsOf(state, rebirths), state.tally
	while true do
		local step = GoalRules.next(state.goalsDone, tally, facts)
		local isPast = step.number > #Goals.List and step.goal.After == nil
		if not step.isMet or (isPast and not state.world.errands) then
			break
		end
		state.coins += GoalRules.reward(SimState.penRate(state), step.goal)
		if step.goal.After then
			tally.big[step.goal.Id], tally.count = true, 0
		elseif step.goal.Kind == "errand" then
			tally.errands = ErrandRules.start(tally.errands + 1, factsOf(state, rebirths))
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
function GoalSim.calmGiant(state: State)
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

return GoalSim
