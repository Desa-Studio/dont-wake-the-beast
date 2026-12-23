--!strict
-- HaulPick: what the player of HaulSim sets out with and which of the beasts that sleep in the map
-- of a seed it goes for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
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

local HaulPick = {}

-- The coins per second `beast` makes in the pen, with its size and no mutation.
function HaulPick.coinsOf(beast: Sleeper): number
	return EconomyRules.beastRate({ species = beast.species, size = beast.size })
end

-- The beasts that sleep in the map of `seed` that `player` brings for `wish`: of those whose mark is
-- reach, the ones that make the most, in the order it meets them from the farthest to the nearest. It
-- trusts the mark as the game shows it, which counts neither the size of the beast nor the rest of
-- the load (UI/World/WeightIndicator).
function HaulPick.pick(player: Player, seed: number, wish: Wish): { Sleeper }
	local home, found = WorldLayout.plot(player.plot).delivery.center, {}
	local last = table.find(Beast.Rarities, wish.rarest) :: number
	for _, spawn in HaulMap.beasts(seed, wish.biome) do
		local species = BeastRegistry.get(spawn.species)
		local mark = MovementRules.indicator(
			player.speed,
			CartRules.loadWeight(species.weight),
			species.sleepDrain,
			SimState.distance(spawn.point, home)
		)
		if mark == "reach" and table.find(Beast.Rarities, species.rarity) :: number <= last then
			table.insert(found, spawn)
		end
	end
	table.sort(found, function(a: Sleeper, b: Sleeper): boolean
		local coinsA, coinsB = HaulPick.coinsOf(a), HaulPick.coinsOf(b)
		return if coinsA == coinsB then a.point.z > b.point.z else coinsA > coinsB
	end)
	local picked = table.move(found, 1, math.min(wish.count, #found), 1, {})
	table.sort(picked, function(a: Sleeper, b: Sleeper): boolean
		return a.point.z < b.point.z
	end)
	return picked
end

return HaulPick
