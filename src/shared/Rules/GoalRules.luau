--!strict
-- GoalRules: what the player is asked to do next once the tutorial is over, how far they are in it, when it
-- is done and what it pays: the list, in order (spec 006), the big goals after it and the errands that come
-- round beside them (ErrandRules, spec 009). The server and the client work it out with these same functions.
local BiomePrices = require(script.Parent.Parent.Config.BiomePrices)
local Goals = require(script.Parent.Parent.Config.Goals)
local Treadmill = require(script.Parent.Parent.Config.Treadmill)
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)
local Collection = require(script.Parent.Parent.Types.Collection)
local Goal = require(script.Parent.Parent.Types.Goal)
local BeastRegistry = require(script.Parent.BeastRegistry)
local ErrandRules = require(script.Parent.ErrandRules)
local RebirthRules = require(script.Parent.RebirthRules)
local TreadmillRules = require(script.Parent.TreadmillRules)
local UpgradeRules = require(script.Parent.UpgradeRules)

type Facts = Goal.Facts
type Goal = Goal.Goal
type Tally = Goal.Tally

-- What goes between the name of the mark of a drink and the coins it cost.
local PAID = "For"

local GoalRules = {}

-- The marks of a beast of `biome` that came home before it opened, and of one hauled from there after that.
function GoalRules.earlyMark(biome: string): string
	return Goals.Deeds.Early .. biome
end

function GoalRules.hauledMark(biome: string): string
	return Goals.Deeds.Hauled .. biome
end

-- The biomes of which, by `tally`, only a beast came home before they opened (Types/Goal.Facts.early).
function GoalRules.earlyOf(tally: Tally): { [string]: boolean }
	local early = {}
	for _, biome in Biome.Names do
		if tally.big[GoalRules.earlyMark(biome)] and not tally.big[GoalRules.hauledMark(biome)] then
			early[biome] = true
		end
	end
	return early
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
			return ErrandRules.isAtLeast(species.rarity, least)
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
		if (facts.early or {})[goal.Biome or ""] then
			return 0
		end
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
	drink = function(facts)
		return if facts.drank ~= nil then 1 else 0
	end,
	help = function(facts)
		return if facts.helped then 1 else 0
	end,
	nap = function(facts)
		return if facts.tucked then 1 else 0
	end,
}
table.freeze(COUNTS)

-- The goal of the list of a player who did `done` of them; nil when none is left.
function GoalRules.at(done: number): Goal?
	return Goals.List[done + 1]
end

-- The goal of Big that goes before the next one of the list for who did `done` of it, `tally` of the others and
-- `rebirths` (Types/Goal.After); nil for none.
function GoalRules.between(done: number, tally: Tally, rebirths: number): Goal?
	for _, goal in Goals.Big do
		local isPast = goal.PassedAt ~= nil and rebirths >= goal.PassedAt
		if goal.After == done and not isPast and not tally.big[goal.Id] then
			return goal
		end
	end
	return nil
end

-- Whether one of Big that does not wait for the end of the list may be asked for now: between two trips, right where it
-- begins, or once no trip goes between any more. Anywhere else two in a row would bring no beast.
local function hasPlace(goal: Goal, done: number, between: Goal?, rebirths: number): boolean
	if goal.From == nil or (done == goal.From and between ~= nil) then
		return true
	end
	for _, other in Goals.Big do
		local isPast = other.PassedAt ~= nil and rebirths >= other.PassedAt
		if other.After and other.After >= done and not isPast then
			return false
		end
	end
	return true
end

-- How much of `goal` the player of `facts` has, never more than it asks. `tally` for one that counts what came home
-- since it was asked for.
function GoalRules.have(goal: Goal, facts: Facts, tally: Tally?): number
	local count = COUNTS[goal.Kind]
	local have = if count then count(facts, goal) elseif tally then tally.count else 0
	return math.min(have, goal.Need)
end

-- Whether the player of `facts` did `goal`: they have all it asks, or a rebirth that takes it is behind
-- them. `tally` as in GoalRules.have.
function GoalRules.isMet(goal: Goal, facts: Facts, tally: Tally?): boolean
	local isPast = goal.PassedAt ~= nil and facts.rebirths >= goal.PassedAt
	return isPast or GoalRules.have(goal, facts, tally) >= goal.Need
end

-- What the coins of the player of `facts` go to in `goal`: a biome, or the cheapest upgrade of a cart that has
-- none; nil for one that is not paid with coins, or is paid already.
local function priceOf(goal: Goal, facts: Facts): number?
	if goal.Kind == "biome" and not isOpen(facts, goal.Biome) then
		return BiomePrices[goal.Biome or ""]
	elseif goal.Kind == "cart" and GoalRules.have(goal, facts) == 0 then
		local cage, suspension = UpgradeRules.price("Cage", 0), UpgradeRules.price("Suspension", 0)
		return math.min(cage or math.huge, suspension or math.huge)
	end
	return nil
end

-- What the HUD counts of `goal`, and out of how much: the coins of a biome or of an upgrade of the cart, the
-- beasts of a pen and how much of its rebirth the player has, out of 1.
function GoalRules.progress(goal: Goal, facts: Facts, tally: Tally): (number, number)
	local price = priceOf(goal, facts)
	if goal.Kind == "errand" then
		return math.min(tally.count, goal.Need), goal.Need
	elseif price then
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

-- Whether the player of `facts` is about to pay for a rebirth or a biome.
local function isSaving(facts: Facts, tally: Tally): boolean
	for _, goal in Goals.Big do
		local isPaid = goal.Kind == "rebirths" or goal.Kind == "biome"
		if isPaid and not tally.big[goal.Id] then
			local have, need = GoalRules.progress(goal, facts, tally)
			if have / need >= (goal.AskFrom or 0) then
				return true
			end
		end
	end
	return false
end

-- The goal of the next biome of the player of `facts`, when they have so much of its price that a rebirth, which
-- takes every coin, should wait for it; nil otherwise.
function GoalRules.biomeFirst(facts: Facts): Goal?
	for _, goals in { Goals.List, Goals.Big } do
		for _, goal in goals do
			if goal.Kind == "biome" and not isOpen(facts, goal.Biome) then
				local price = BiomePrices[goal.Biome or ""]
				return if facts.coins >= price * Goals.BiomeFirst then goal else nil
			end
		end
	end
	return nil
end

-- Whether it is time to ask the player of `facts` for `goal`, which is not met.
local function isAsked(goal: Goal, facts: Facts, tally: Tally): boolean
	if goal.Kind == "legendary" then
		return facts.legendary ~= nil
	elseif goal.Kind == "mutant" then
		return facts.mutant == true
	elseif goal.Kind == "help" then
		return facts.calls == true
	elseif goal.Kind == "nap" then
		return facts.canTuck == true
	elseif goal.Kind == "drink" then
		local price = TreadmillRules.drinkPrice(facts.rebirths)
		return facts.coins >= price * Goals.DrinkFrom and not isSaving(facts, tally)
	elseif goal.Kind == "beastOf" then
		-- A rebirth takes the Speed and leaves the biome open: its beasts may be too heavy for a while.
		return table.find(facts.within or {}, goal.Biome or "") ~= nil
	elseif goal.AskFrom == nil then
		return true
	end
	local have, need = GoalRules.progress(goal, facts, tally)
	return have / need >= goal.AskFrom
end

-- Whether `goal`, of Big, is for a player who did `done` goals of the list and `tally` of the others, and has
-- `between` before the next one of the list.
local function isTheirs(goal: Goal, done: number, tally: Tally, between: Goal?): boolean
	if goal.After then
		return goal == between
	end
	return done >= (goal.From or #Goals.List) and not tally.big[goal.Id]
end

-- The first goal of Big that is theirs and `accepts` takes.
local function firstBig(
	done: number,
	tally: Tally,
	between: Goal?,
	isMet: boolean,
	accepts: (goal: Goal) -> boolean
): Goal.Step?
	for index, goal in Goals.Big do
		if isTheirs(goal, done, tally, between) and accepts(goal) then
			return { number = #Goals.List + index, goal = goal, isMet = isMet }
		end
	end
	return nil
end

-- What a player who did `done` goals of the list and `tally` of the others is paid now or, with nothing to
-- pay, asked for: the big goals that do not wait for the list, those that go before its next one, the list, the
-- other big goals, and an errand while none of them is at hand.
function GoalRules.next(done: number, tally: Tally, facts: Facts): Goal.Step
	local listed, number = GoalRules.at(done), done + 1
	local between = GoalRules.between(done, tally, facts.rebirths)
	if listed and between == nil and GoalRules.isMet(listed, facts) then
		return { number = number, goal = listed, isMet = true }
	end
	local met = firstBig(done, tally, between, true, function(goal)
		return GoalRules.isMet(goal, facts, tally)
	end)
	if met then
		return met
	end
	local errand, turn = ErrandRules.at(tally.errands)
	local hasErrands = done >= Goals.ErrandsFrom
	local isDone = hasErrands and tally.count >= errand.Need
	local asked = if isDone
		then nil
		else firstBig(done, tally, between, false, function(goal)
			return hasPlace(goal, done, between, facts.rebirths) and isAsked(goal, facts, tally)
		end)
	if asked then
		return asked
	elseif listed and (not hasErrands or (not isDone and isAsked(listed, facts, tally))) then
		return { number = number, goal = listed, isMet = false }
	end
	return { number = #Goals.List + #Goals.Big + turn, goal = errand, isMet = isDone }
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
	local between = GoalRules.between(done, tally, facts.rebirths)
	if number <= listed then
		local isTurn = number == done + 1 and between == nil
		local goal = if isTurn then GoalRules.at(done) else nil
		return goal, goal ~= nil and GoalRules.isMet(goal, facts)
	elseif number <= listed + big then
		local goal = Goals.Big[number - listed]
		local isOpenYet = isTheirs(goal, done, tally, between)
		return if isOpenYet then goal else nil, isOpenYet and GoalRules.isMet(goal, facts, tally)
	end
	local errand, turn = ErrandRules.at(tally.errands)
	local isIt = done >= Goals.ErrandsFrom and number == listed + big + turn
	return if isIt then errand else nil, isIt and tally.count >= errand.Need
end

-- Whether there is nothing left to do for the goal that ClaimGoal calls `number`: it is met or collected. Another
-- goal that is asked for meanwhile does not end it.
function GoalRules.isOver(number: number, done: number, tally: Tally, facts: Facts): boolean
	local goal, isMet = GoalRules.claimed(number, done, tally, facts)
	return goal == nil or isMet
end

-- The mark in Tally.big of an Energy Drink that cost `paid` coins, wherever it was bought.
function GoalRules.drinkMark(paid: number): string
	return `{Goals.Deeds.Drank}{PAID}{paid}`
end

-- The coins that the drink `tally` has a mark of took; nil without one. The first marks had the rebirths of
-- who bought it at their treadmill instead: "drank2".
function GoalRules.drinkPaid(tally: Tally): number?
	for name in tally.big do
		local paid = string.match(name, `^{Goals.Deeds.Drank}{PAID}(%d+)$`)
		if paid then
			return tonumber(paid)
		end
	end
	for rebirths = 0, #Treadmill.Levels - 1 do
		if tally.big[`{Goals.Deeds.Drank}{rebirths}`] then
			return TreadmillRules.drinkPrice(rebirths)
		end
	end
	return nil
end

-- The coins `goal`, or one of the list without it, pays a player whose pen makes `rate` coins per second. That
-- of the first Energy Drink gives back a share of the `paid` coins it cost: today one may cost more, and the
-- night peddler asks for less.
function GoalRules.reward(rate: number, goal: Goal?, paid: number?): number
	local seconds = if goal and goal.Seconds then goal.Seconds else Goals.RewardSeconds
	local coins = rate * seconds
	if goal and goal.Kind == "errand" and goal.Seconds == nil then
		coins = rate * Goals.ErrandSeconds
	elseif goal and goal.Kind == "drink" then
		coins = (paid or TreadmillRules.drinkPrice(0)) * Goals.DrinkShare
	end
	return math.max(math.floor(coins), Goals.RewardMin)
end

return GoalRules
