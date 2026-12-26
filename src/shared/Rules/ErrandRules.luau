--!strict
-- ErrandRules: the small goals that come round for ever (spec 009): whose turn it is, which one can be
-- started and what each counts. A fetch and another thing take turns: a while on the treadmill, a sleeping
-- giant to go and see, an upgrade that costs next to nothing.
local BiomePrices = require(script.Parent.Parent.Config.BiomePrices)
local Giant = require(script.Parent.Parent.Config.Giant)
local Goals = require(script.Parent.Parent.Config.Goals)
local Beast = require(script.Parent.Parent.Types.Beast)
local Economy = require(script.Parent.Parent.Types.Economy)
local Goal = require(script.Parent.Parent.Types.Goal)
local BeastRegistry = require(script.Parent.BeastRegistry)
local GiantRules = require(script.Parent.GiantRules)
local MovementRules = require(script.Parent.MovementRules)
local RebirthRules = require(script.Parent.RebirthRules)
local UpgradeRules = require(script.Parent.UpgradeRules)

type Facts = Goal.Facts
type Goal = Goal.Goal

local ErrandRules = {}

-- How many errands of the round, and of those before `index` in it, are visits.
local function visitsBefore(index: number): number
	local count = 0
	for turn = 1, index - 1 do
		count += if Goals.Errands[turn].Task == "visit" then 1 else 0
	end
	return count
end

-- Whether a beast of `rarity` is of `least` or better.
function ErrandRules.isAtLeast(rarity: Beast.Rarity, least: Beast.Rarity): boolean
	local rank, needed = table.find(Beast.Rarities, rarity), table.find(Beast.Rarities, least)
	return rank ~= nil and needed ~= nil and rank >= needed
end

-- The errand of a player who was paid `errands` of them, and its place in the round. Whatever number was
-- saved with another list, there is one.
function ErrandRules.at(errands: number): (Goal, number)
	local index = errands % #Goals.Errands + 1
	return Goals.Errands[index], index
end

-- The coins that the player of `facts` may spend and hardly notice: a small share of the next thing they
-- save for, a rebirth or a biome, whichever costs less. No limit once there is none.
local function spare(facts: Facts): number
	local step = RebirthRules.next(facts.rebirths)
	local cheapest = if step then step.Coins else math.huge
	for name, price in BiomePrices do
		if not table.find(facts.biomes, name) then
			cheapest = math.min(cheapest, price)
		end
	end
	return cheapest * Goals.SpareShare
end

-- Whether the player of `facts` can buy an upgrade now with what they hardly notice.
local function hasUpgrade(facts: Facts): boolean
	local hasCart, most = RebirthRules.cartsFor(facts.rebirths) > 0, spare(facts)
	-- Reason: the levels are read by name.
	local levels = (facts.upgrades :: any) :: { [string]: number }
	for _, name in Economy.UpgradeNames do
		local input = { name = name, level = levels[name], coins = facts.coins, hasCart = hasCart }
		local price = UpgradeRules.price(name, levels[name])
		if price and price <= most and UpgradeRules.canBuy(input) then
			return true
		end
	end
	return false
end

-- The giant that a player who was paid `errands` of them goes to see, of those where `biomes` lets them
-- go: another one each time. Nil when the errand in course is not a visit.
function ErrandRules.giantOf(errands: number, biomes: { string }): string?
	local errand, index = ErrandRules.at(errands)
	if errand.Task ~= "visit" then
		return nil
	end
	local open: { string } = {}
	for _, name in Goals.Visits do
		local biome = Giant.Places[name].Biome
		if biome == nil or table.find(biomes, biome) then
			table.insert(open, name)
		end
	end
	local rounds = errands // #Goals.Errands
	local visits = rounds * visitsBefore(#Goals.Errands + 1) + visitsBefore(index)
	return open[visits % #open + 1]
end

-- Whether the player of `facts` can start now the errand of who was paid `errands` of them: there is an upgrade
-- to buy that does not eat into what they save, or the giant is no long walk away. After a rebirth the
-- farthest one takes two minutes.
local function canStart(errands: number, facts: Facts): boolean
	if ErrandRules.at(errands).Task == "upgrade" then
		return hasUpgrade(facts)
	end
	local giant = ErrandRules.giantOf(errands, facts.biomes)
	local walker = { biomes = facts.biomes, walkSpeed = MovementRules.walkSpeed(facts.speed) }
	return giant == nil or GiantRules.isInTime(giant, walker)
end

-- `errands`, or how many it would be past those that the player of `facts` cannot start now.
function ErrandRules.start(errands: number, facts: Facts): number
	for turn = errands, errands + #Goals.Errands - 1 do
		if canStart(turn, facts) then
			return turn
		end
	end
	return errands
end

-- Whether who stands at `position` sees the giant `name` from near.
function ErrandRules.isVisiting(name: string, position: Vector3): boolean
	local spot = GiantRules.nearestSpot(name, position)
	return (spot - Vector2.new(position.X, position.Z)).Magnitude <= Goals.VisitStuds
end

-- A beast that came home, and its mother, for one that was laid with her.
export type Brought = {
	read species: string,
	read mutation: Beast.Mutation?,
	read size: Beast.Size?,
	read mother: Beast.Mother?,
}

-- Whether `entry` counts for `errand`.
function ErrandRules.counts(errand: Goal, entry: Brought): boolean
	if errand.Task ~= "bring" or not BeastRegistry.has(entry.species) then
		return false
	end
	local species = BeastRegistry.get(entry.species)
	local lay = errand.Lay
	if lay and errand.Kind == "errand" and errand.Rarity == nil then
		-- Who is asked for the one that sleeps near is not paid for another, which would take it away.
		return entry.species == lay.Species
			and (lay.Mutation == nil or entry.mutation == lay.Mutation)
			and (lay.Size == nil or entry.size == lay.Size)
			and (lay.Mother == nil or entry.mother == lay.Mother)
	end
	return (errand.Biome == nil or species.biome == errand.Biome)
		and (errand.Rarity == nil or ErrandRules.isAtLeast(species.rarity, errand.Rarity))
end

return ErrandRules
