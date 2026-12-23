--!strict
-- CollectionRules: what a beast counts as in the collection, what a pen has already shown, how far
-- a player is in each biome and when its reward can be collected (decision D95).
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)
local Collection = require(script.Parent.Parent.Types.Collection)
local Economy = require(script.Parent.Parent.Types.Economy)
local BeastRegistry = require(script.Parent.BeastRegistry)

-- The rarity that no reward asks for.
local LEGENDARY: Beast.Rarity = "Legendary"

local CollectionRules = {}

-- The form `entry` counts as: its mutation, or Normal without one. The size does not count.
function CollectionRules.formOf(entry: Economy.PenEntry): Collection.Form
	return entry.mutation or "Normal"
end

-- Every species and form among `beasts`, in a new table on every call.
function CollectionRules.fromBeasts(beasts: { Economy.PenEntry }): Collection.Obtained
	local obtained: Collection.Obtained = {}
	for _, entry in beasts do
		local forms = obtained[entry.species] or {}
		forms[CollectionRules.formOf(entry)] = true
		obtained[entry.species] = forms
	end
	return obtained
end

-- A copy of `obtained` with `entry` noted, and whether its species or its form was new.
function CollectionRules.note(
	obtained: Collection.Obtained,
	entry: Economy.PenEntry
): (Collection.Obtained, boolean)
	local form = CollectionRules.formOf(entry)
	local before = obtained[entry.species] or {}
	local forms = table.clone(before)
	forms[form] = true
	local noted = table.clone(obtained)
	noted[entry.species] = forms
	return noted, before[form] == nil
end

-- The species of `biome` that its reward asks for: every one that is not Legendary.
function CollectionRules.speciesOf(biome: string): { Beast.Species }
	local asked = {}
	for _, species in BeastRegistry.inBiome(biome) do
		if species.rarity ~= LEGENDARY then
			table.insert(asked, species)
		end
	end
	return asked
end

-- How many species of `biome` are in `obtained`, in any form, and how many there are to have. A
-- Legendary counts in neither, and a species the game does not have is ignored.
function CollectionRules.progress(obtained: Collection.Obtained, biome: string): (number, number)
	local have, asked = 0, CollectionRules.speciesOf(biome)
	for _, species in asked do
		have += if obtained[species.id] then 1 else 0
	end
	return have, #asked
end

-- Whether the reward of `biome` still misses a species, can be collected or was. A biome without
-- species never pays.
function CollectionRules.claimState(
	view: Collection.CollectionView,
	biome: string
): Collection.ClaimState
	if view.claimed[biome] then
		return "claimed"
	end
	local have, total = CollectionRules.progress(view.obtained, biome)
	return if total > 0 and have == total then "ready" else "open"
end

-- Whether `obtained` has every species of the game that is not Legendary.
function CollectionRules.isComplete(obtained: Collection.Obtained): boolean
	for _, biome in Biome.Names do
		local have, total = CollectionRules.progress(obtained, biome)
		if have < total then
			return false
		end
	end
	return true
end

return CollectionRules
