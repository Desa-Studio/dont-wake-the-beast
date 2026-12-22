--!strict
-- BiomeRules: which biomes a player has open, what each costs and whether they can buy it
-- (decision D78). `owned` is what the profile bought, and `available` the biomes this server has,
-- in order, as WorldLayout.biomes() lists them: a biome that was cut is open to nobody.
local BiomePrices = require(script.Parent.Parent.Config.BiomePrices)

local BiomeRules = {}

-- Whether `name` is open to a player who bought `owned`: the first biome of the order always.
function BiomeRules.isOpen(owned: { string }, name: string, available: { string }): boolean
	local index = table.find(available, name)
	return index == 1 or (index ~= nil and table.find(owned, name) ~= nil)
end

-- The coins that open `name`; nil for the first biome, which nobody buys.
function BiomeRules.priceOf(name: string): number?
	return BiomePrices[name]
end

-- Whether a player who bought `owned` and has `coins` can buy `name`, and why not: not_available,
-- already_open, needs_previous and no_coins, in that order.
function BiomeRules.canBuy(
	owned: { string },
	name: string,
	coins: number,
	available: { string }
): (boolean, string?)
	local index, price = table.find(available, name), BiomeRules.priceOf(name)
	if index == nil then
		return false, "not_available"
	end
	if BiomeRules.isOpen(owned, name, available) then
		return false, "already_open"
	end
	if not BiomeRules.isOpen(owned, available[index - 1], available) then
		return false, "needs_previous"
	end
	if price == nil then
		return false, "not_available"
	end
	if coins < price then
		return false, "no_coins"
	end
	return true, nil
end

return BiomeRules
