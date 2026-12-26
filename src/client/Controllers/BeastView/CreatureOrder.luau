--!strict
-- CreatureOrder: which species make their meshes first when the client starts: those of the biome nearest to the
-- plaza, from Common to the rarest, and so on. That is how a player meets them, and where the tutorial and the
-- goals send who has just come.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)

local CreatureOrder = {}

-- The species of `creatures` in that order; one of no biome goes after them all.
function CreatureOrder.of(creatures: { [string]: Creature.Creature }): { string }
	local order: { string } = {}
	for _, biome in WorldLayout.biomes() do
		for _, species in BeastRegistry.inBiome(biome) do
			if creatures[species.id] then
				table.insert(order, species.id)
			end
		end
	end
	for species in creatures do
		if table.find(order, species) == nil then
			table.insert(order, species)
		end
	end
	return order
end

return CreatureOrder
