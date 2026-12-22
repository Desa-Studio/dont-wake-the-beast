--!strict
-- LegendaryRules: when the next Legendary comes, in which biome and of which species, from rolls
-- between 0 and 1 the caller makes (decision D81).
local Config = require(script.Parent.Parent.Config.Legendary)

local LegendaryRules = {}

-- Returns the id of the Legendary of `biome`, or nil for a biome without one.
function LegendaryRules.speciesOf(biome: string): string?
	for _, species in Config.Species do
		if species.biome == biome then
			return species.id
		end
	end
	return nil
end

-- Returns when the next Legendary comes after one at `now`: between the two ends of
-- SpawnEverySeconds later, the shortest for a `roll` of 0 and the longest for one of 1.
function LegendaryRules.nextAt(now: number, roll: number): number
	local shortest, longest = Config.SpawnEverySeconds[1], Config.SpawnEverySeconds[2]
	return now + shortest + (longest - shortest) * roll
end

-- Returns one of `biomes`, each as likely as the others, among those that have a Legendary.
-- Throws when none does.
function LegendaryRules.pick(biomes: { string }, roll: number): string
	local able = {}
	for _, biome in biomes do
		if LegendaryRules.speciesOf(biome) then
			table.insert(able, biome)
		end
	end
	if #able == 0 then
		error("LegendaryRules.pick: no biome with a Legendary", 2)
	end
	-- A roll of exactly 1 still falls in the last one.
	return able[math.min(math.floor(roll * #able) + 1, #able)]
end

return LegendaryRules
