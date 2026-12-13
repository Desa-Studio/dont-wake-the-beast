--!strict
-- BeastRegistry: finds a species of Config/Beasts by its id, or lists those of a biome.
local Beasts = require(script.Parent.Parent.Config.Beasts)
local Beast = require(script.Parent.Parent.Types.Beast)

local BeastRegistry = {}

local byId: { [string]: Beast.Species } = {}
for _, species in Beasts do
	byId[species.id] = species
end
table.freeze(byId)

-- Returns the species of `id`. Throws `unknown species "<id>"` for an id Config/Beasts lacks.
function BeastRegistry.get(id: string): Beast.Species
	local species = byId[id]
	if not species then
		error(`unknown species "{id}"`, 2)
	end
	return species
end

-- Returns whether Config/Beasts has a species of `id`.
function BeastRegistry.has(id: string): boolean
	return byId[id] ~= nil
end

-- Returns the species of `biome` from Common to the rarest; those of one rarity keep the order of
-- Config/Beasts. Empty for a biome without species.
function BeastRegistry.inBiome(biome: string): { Beast.Species }
	local found = {}
	for _, rarity in Beast.Rarities do
		for _, species in Beasts do
			if species.biome == biome and species.rarity == rarity then
				table.insert(found, species)
			end
		end
	end
	return found
end

return BeastRegistry
