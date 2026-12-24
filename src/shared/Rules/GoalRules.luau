--!strict
-- GoalRules: which goal comes next once the tutorial is over, how far the player is in it, when it is done
-- and what it pays (spec 006). The server and the client work it out with these same functions.
local Goals = require(script.Parent.Parent.Config.Goals)
local Beast = require(script.Parent.Parent.Types.Beast)
local Collection = require(script.Parent.Parent.Types.Collection)
local Goal = require(script.Parent.Parent.Types.Goal)
local BeastRegistry = require(script.Parent.BeastRegistry)

type Facts = Goal.Facts
type Goal = Goal.Goal

-- The rarities from Epic up.
local HIGH: { [Beast.Rarity]: boolean } = { Epic = true, Legendary = true }
table.freeze(HIGH)

local GoalRules = {}

-- Whether `collection` has a species that `accepts` takes. One that this server does not have counts for
-- nothing.
local function hasSpecies(
	collection: Collection.Obtained,
	accepts: (species: Beast.Species) -> boolean
): boolean
	for id in collection do
		if BeastRegistry.has(id) and accepts(BeastRegistry.get(id)) then
			return true
		end
	end
	return false
end

-- How much each kind of goal counts for the player of `facts`.
local COUNTS: { [Goal.Kind]: (facts: Facts, goal: Goal) -> number } = {
	beasts = function(facts)
		return facts.beasts
	end,
	speed = function(facts)
		return math.floor(facts.speed)
	end,
	upgrades = function(facts)
		local levels = facts.upgrades
		return levels.Pen
			+ levels.Feeder
			+ levels.CalmKit
			+ levels.SoftGrip
			+ levels.Cage
			+ levels.Suspension
	end,
	cart = function(facts)
		return facts.upgrades.Cage + facts.upgrades.Suspension
	end,
	epic = function(facts)
		local has = hasSpecies(facts.collection, function(species)
			return HIGH[species.rarity] == true
		end)
		return if has then 1 else 0
	end,
	biome = function(facts, goal)
		return if goal.Biome and table.find(facts.biomes, goal.Biome) then 1 else 0
	end,
	beastOf = function(facts, goal)
		local has = hasSpecies(facts.collection, function(species)
			return species.biome == goal.Biome
		end)
		return if has then 1 else 0
	end,
	rebirths = function(facts)
		return facts.rebirths
	end,
}
table.freeze(COUNTS)

-- The goal of a player who did `done` of them; nil when none is left.
function GoalRules.at(done: number): Goal?
	return Goals.List[done + 1]
end

-- How much of `goal` the player of `facts` has, never more than it asks.
function GoalRules.have(goal: Goal, facts: Facts): number
	return math.min(COUNTS[goal.Kind](facts, goal), goal.Need)
end

-- Whether the player of `facts` did `goal`: they have all it asks, or a rebirth that takes it is behind
-- them.
function GoalRules.isMet(goal: Goal, facts: Facts): boolean
	local isPast = goal.PassedAt ~= nil and facts.rebirths >= goal.PassedAt
	return isPast or GoalRules.have(goal, facts) >= goal.Need
end

-- The coins a goal pays a player whose pen makes `rate` coins per second.
function GoalRules.reward(rate: number): number
	return math.max(math.floor(rate * Goals.RewardSeconds), Goals.RewardMin)
end

return GoalRules
