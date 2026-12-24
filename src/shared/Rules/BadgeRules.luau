--!strict
-- BadgeRules: which badges a player earned with what the server knows of them (spec 007, I1). The server
-- looks again after each thing that may earn one, so a badge made later still reaches whoever did it.
local Badge = require(script.Parent.Parent.Types.Badge)
local Collection = require(script.Parent.Parent.Types.Collection)
local BeastRegistry = require(script.Parent.BeastRegistry)
local CollectionRules = require(script.Parent.CollectionRules)

type BadgeName = Badge.BadgeName
type Facts = Badge.Facts

-- Whether `collection` has a beast with the mutation `form`, of any species.
local function hasForm(collection: Collection.Obtained, form: Collection.Form): boolean
	for _, forms in collection do
		if forms[form] then
			return true
		end
	end
	return false
end

-- Whether `collection` has a Legendary; a species this server does not have is none.
local function hasLegendary(collection: Collection.Obtained): boolean
	for id in collection do
		if BeastRegistry.has(id) and BeastRegistry.get(id).rarity == "Legendary" then
			return true
		end
	end
	return false
end

local function hasBiome(name: string): (facts: Facts) -> boolean
	return function(facts)
		return table.find(facts.biomes, name) ~= nil
	end
end

-- What earns each badge. `GiantCalmed` is not here: whoever sees it happen asks for it.
local EARNS: { [BadgeName]: (facts: Facts) -> boolean } = {
	FirstBeast = function(facts)
		return next(facts.collection) ~= nil
	end,
	FirstRebirth = function(facts)
		return facts.rebirths >= 1
	end,
	FullPen = function(facts)
		return facts.isPenFull
	end,
	OpenSwamp = hasBiome("Swamp"),
	OpenCanyon = hasBiome("Canyon"),
	OpenFrost = hasBiome("Frost"),
	OpenVolcano = hasBiome("Volcano"),
	FirstCrystal = function(facts)
		return hasForm(facts.collection, "Crystal")
	end,
	FirstShadow = function(facts)
		return hasForm(facts.collection, "Shadow")
	end,
	FirstLegendary = function(facts)
		return hasLegendary(facts.collection)
	end,
	AllBeasts = function(facts)
		return CollectionRules.isComplete(facts.collection)
	end,
}
table.freeze(EARNS)

local BadgeRules = {}

-- The badges that the player of `facts` earned, in the order of Types/Badge.Names.
function BadgeRules.earned(facts: Facts): { BadgeName }
	local earned: { BadgeName } = {}
	for _, name in Badge.Names do
		local earns = EARNS[name]
		if earns and earns(facts) then
			table.insert(earned, name)
		end
	end
	return earned
end

return BadgeRules
