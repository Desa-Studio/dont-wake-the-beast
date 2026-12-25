--!strict
-- GoalRules: what the player is asked to do next once the tutorial is over, how far they are in it, when it
-- is done and what it pays: the list, in order (spec 006), the big goals after it and the errands that come
-- round beside them (spec 009). The server and the client work it out with these same functions.
local BiomePrices = require(script.Parent.Parent.Config.BiomePrices)
local Goals = require(script.Parent.Parent.Config.Goals)
local Beast = require(script.Parent.Parent.Types.Beast)
local Collection = require(script.Parent.Parent.Types.Collection)
local Economy = require(script.Parent.Parent.Types.Economy)
local Goal = require(script.Parent.Parent.Types.Goal)
local BeastRegistry = require(script.Parent.BeastRegistry)
local RebirthRules = require(script.Parent.RebirthRules)

type Facts = Goal.Facts
type Goal = Goal.Goal
type Tally = Goal.Tally

local GoalRules = {}

-- Whether a beast of `rarity` is of `least` or better.
function GoalRules.isAtLeast(rarity: Beast.Rarity, least: Beast.Rarity): boolean
	local rank, needed = table.find(Beast.Rarities, rarity), table.find(Beast.Rarities, least)
	return rank ~= nil and needed ~= nil and rank >= needed
end

-- How many species of `collection` `accepts` takes. One that this server does not have counts for nothing.
local function countSpecies(
	collection: Collection.Obtained,
	accepts: (species: Beast.Species, forms: { [string]: boolean }) -> boolean
): number
	local count = 0
	for id, forms in collection do
		if BeastRegistry.has(id) and accepts(BeastRegistry.get(id), forms) then
			count += 1
		end
	end
	return count
end

-- 1 when `collection` has a beast of `least` or better, and 0 without one.
local function hasRarity(collection: Collection.Obtained, least: Beast.Rarity): number
	return math.min(
		1,
		countSpecies(collection, function(species)
			return GoalRules.isAtLeast(species.rarity, least)
		end)
	)
end

local function isOpen(facts: Facts, biome: string?): boolean
	return biome ~= nil and table.find(facts.biomes, biome) ~= nil
end

-- How much each kind of goal counts for the player of `facts`. An errand counts apart, in the Tally.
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
		return hasRarity(facts.collection, "Epic")
	end,
	biome = function(facts, goal)
		return if isOpen(facts, goal.Biome) then 1 else 0
	end,
	beastOf = function(facts, goal)
		return countSpecies(facts.collection, function(species)
			return species.biome == goal.Biome
		end)
	end,
	rebirths = function(facts)
		return facts.rebirths
	end,
	mutant = function(facts)
		return countSpecies(facts.collection, function(_, forms)
			for _, mutation in Beast.Mutations do
				if forms[mutation] then
					return true
				end
			end
			return false
		end)
	end,
	legendary = function(facts)
		return hasRarity(facts.collection, "Legendary")
	end,
	species = function(facts)
		return countSpecies(facts.collection, function()
			return true
		end)
	end,
	fullPen = function(facts)
		return if facts.beasts >= facts.penSpace then 1 else 0
	end,
	giant = function(facts)
		return if facts.giant then 1 else 0
	end,
}
table.freeze(COUNTS)

-- The goal of the list of a player who did `done` of them; nil when none is left.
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

-- The errand of a player who was paid `errands` of them, and its place in the round.
function GoalRules.errand(errands: number): (Goal, number)
	local index = errands % #Goals.Errands + 1
	return Goals.Errands[index], index
end

-- What the HUD counts of `goal`, and out of how much: the coins of a biome, the beasts of a pen and how
-- much of its rebirth the player has, out of 1.
function GoalRules.progress(goal: Goal, facts: Facts, tally: Tally): (number, number)
	local price = if goal.Kind == "biome" then BiomePrices[goal.Biome or ""] else nil
	if goal.Kind == "errand" then
		return math.min(tally.count, goal.Need), goal.Need
	elseif price and not isOpen(facts, goal.Biome) then
		return math.min(facts.coins, price), price
	elseif goal.Kind == "fullPen" then
		return math.min(facts.beasts, facts.penSpace), facts.penSpace
	elseif goal.Kind == "rebirths" and facts.rebirths < goal.Need then
		local isNext = facts.rebirths == goal.Need - 1
		local share = RebirthRules.progress(facts.rebirths, facts.speed, facts.coins)
		return if isNext and share then share else 0, 1
	end
	return GoalRules.have(goal, facts), goal.Need
end

-- Whether it is time to ask the player of `facts` for `goal`, which is not met.
local function isAsked(goal: Goal, facts: Facts, tally: Tally): boolean
	if goal.Kind == "legendary" then
		return facts.legendary ~= nil
	elseif goal.Kind == "mutant" then
		return facts.mutant == true
	elseif goal.Kind == "beastOf" then
		-- A rebirth takes the Speed and leaves the biome open: its beasts are too heavy for a while.
		return table.find(facts.within or {}, goal.Biome or "") ~= nil
	elseif goal.AskFrom == nil then
		return true
	end
	local have, need = GoalRules.progress(goal, facts, tally)
	return have / need >= goal.AskFrom
end

-- The first goal of Big that `tally` does not have and `accepts` takes.
local function firstBig(tally: Tally, isMet: boolean, accepts: (goal: Goal) -> boolean): Goal.Step?
	for index, goal in Goals.Big do
		if not tally.big[goal.Id] and accepts(goal) then
			return { number = #Goals.List + index, goal = goal, isMet = isMet }
		end
	end
	return nil
end

-- What a player who did `done` goals of the list and `tally` of the others is paid now or, with nothing to
-- pay, asked for: the list first, then the big goals, and an errand while none of them is at hand.
function GoalRules.next(done: number, tally: Tally, facts: Facts): Goal.Step
	local listed, number = GoalRules.at(done), done + 1
	if listed and GoalRules.isMet(listed, facts) then
		return { number = number, goal = listed, isMet = true }
	elseif listed == nil then
		local met = firstBig(tally, true, function(goal)
			return GoalRules.isMet(goal, facts)
		end)
		if met then
			return met
		end
	end
	local errand, turn = GoalRules.errand(tally.errands)
	local isDone, hasErrands = tally.count >= errand.Need, done >= Goals.ErrandsFrom
	if listed and (not hasErrands or (not isDone and isAsked(listed, facts, tally))) then
		return { number = number, goal = listed, isMet = false }
	end
	local asked = if listed or isDone
		then nil
		else firstBig(tally, false, function(goal)
			return isAsked(goal, facts, tally)
		end)
	return asked or { number = #Goals.List + #Goals.Big + turn, goal = errand, isMet = isDone }
end

-- The goal that ClaimGoal calls `number`, for a player who did `done` of the list and `tally` of the others,
-- or nil when it is not theirs to claim; and whether it is met.
function GoalRules.claimed(
	number: number,
	done: number,
	tally: Tally,
	facts: Facts
): (Goal?, boolean)
	local listed, big = #Goals.List, #Goals.Big
	if number <= listed then
		local goal = if number == done + 1 then GoalRules.at(done) else nil
		return goal, goal ~= nil and GoalRules.isMet(goal, facts)
	elseif number <= listed + big then
		local goal = Goals.Big[number - listed]
		local isOpenYet = done >= listed and not tally.big[goal.Id]
		return if isOpenYet then goal else nil, isOpenYet and GoalRules.isMet(goal, facts)
	end
	local errand, turn = GoalRules.errand(tally.errands)
	local isIt = done >= Goals.ErrandsFrom and number == listed + big + turn
	return if isIt then errand else nil, isIt and tally.count >= errand.Need
end

-- Whether `entry`, a beast that came home, counts for `errand`.
function GoalRules.counts(errand: Goal, entry: Economy.PenEntry): boolean
	if not BeastRegistry.has(entry.species) then
		return false
	end
	local species = BeastRegistry.get(entry.species)
	return (errand.Biome == nil or species.biome == errand.Biome)
		and (errand.Rarity == nil or GoalRules.isAtLeast(species.rarity, errand.Rarity))
		and (errand.Size == nil or entry.size == errand.Size)
end

-- The coins `goal`, or one of the list without it, pays a player whose pen makes `rate` coins per second.
function GoalRules.reward(rate: number, goal: Goal?): number
	local isErrand = goal ~= nil and goal.Kind == "errand"
	local seconds = if isErrand then Goals.ErrandSeconds else Goals.RewardSeconds
	return math.max(math.floor(rate * seconds), Goals.RewardMin)
end

return GoalRules
