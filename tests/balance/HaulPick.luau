--!strict
-- HaulPick: what the player of HaulSim sets out with and which of the beasts that sleep in the map
-- of a seed it goes for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local HaulMap = require(script.Parent.HaulMap)
local SimState = require(script.Parent.SimState)

type Sleeper = HaulMap.Sleeper

-- What the player sets out with: `slots` says which cart it pulls and `calms`, whether it uses Calm.
export type Player = {
	read speed: number,
	read levels: { [Economy.UpgradeName]: number },
	read slots: number,
	read plot: number,
	read calms: boolean,
}
-- What it goes for: at most `count` beasts of `biome`, none rarer than `rarest`.
export type Wish = { read biome: string, read count: number, read rarest: Beast.Rarity }

-- The marks a player trusts.
export type Marks = { [MovementRules.Indicator]: boolean }
-- What a player who goes by the marks looks for next: at most `count` beasts, none rarer than
-- `rarest`, whose mark is one of `marks`, and none deeper in the world than `from`.
export type Look = {
	read count: number,
	read rarest: Beast.Rarity,
	read marks: Marks,
	read from: number,
}

local HaulPick = {}

-- The coins per second `beast` makes in the pen, with its size and no mutation.
function HaulPick.coinsOf(beast: Sleeper): number
	return EconomyRules.beastRate({ species = beast.species, size = beast.size })
end

local function rankOf(rarity: Beast.Rarity): number
	return table.find(Beast.Rarities, rarity) :: number
end

-- The `count` beasts of `found` that make the most, from the farthest to the nearest.
local function best(found: { Sleeper }, count: number): { Sleeper }
	table.sort(found, function(a: Sleeper, b: Sleeper): boolean
		local coinsA, coinsB = HaulPick.coinsOf(a), HaulPick.coinsOf(b)
		return if coinsA == coinsB then a.point.z > b.point.z else coinsA > coinsB
	end)
	local picked = table.move(found, 1, math.min(count, #found), 1, {})
	table.sort(picked, function(a: Sleeper, b: Sleeper): boolean
		return a.point.z < b.point.z
	end)
	return picked
end

-- The mark over `beast` for a player who carries what `haul` says, as the game shows it.
function HaulPick.markOf(haul: HaulRules.Haul, beast: Sleeper): MovementRules.Indicator
	return HaulRules.mark(haul, { species = beast.species, size = beast.size, at = beast.point })
end

-- Where the player of `haul` goes next among the beasts of `left`, or nil when none will do: the
-- farthest of those that make the most.
function HaulPick.next(haul: HaulRules.Haul, left: { Sleeper }, look: Look): Sleeper?
	local found = {}
	for _, beast in left do
		local rank = rankOf(BeastRegistry.get(beast.species).rarity)
		local isAhead = beast.point.z >= look.from
		if isAhead and rank <= rankOf(look.rarest) and look.marks[HaulPick.markOf(haul, beast)] then
			table.insert(found, beast)
		end
	end
	return best(found, look.count)[1]
end

-- The beasts that sleep in the map of `seed` that `player` brings for `wish`: of those that would get
-- home asleep alone, the ones that make the most, in the order it meets them from the farthest to the
-- nearest. This player chooses them all before it sets out and counts neither their size nor how they
-- weigh together: the game's mark did the same until R001-T120.
function HaulPick.pick(player: Player, seed: number, wish: Wish): { Sleeper }
	local home, found = WorldLayout.plot(player.plot).delivery.center, {}
	for _, spawn in HaulMap.beasts(seed, wish.biome) do
		local species = BeastRegistry.get(spawn.species)
		local mark = MovementRules.indicator(
			player.speed,
			CartRules.loadWeight(species.weight),
			species.sleepDrain,
			SimState.distance(spawn.point, home)
		)
		if mark == "reach" and rankOf(species.rarity) <= rankOf(wish.rarest) then
			table.insert(found, spawn)
		end
	end
	return best(found, wish.count)
end

return HaulPick
