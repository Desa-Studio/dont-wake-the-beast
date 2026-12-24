--!strict
-- CollectionRules: what a beast counts as in the collection, what a pen has already shown, how far
-- a player is in each biome, when its reward can be collected (decision D95) and what each new species
-- and mutation pays (spec 007).
local Config = require(script.Parent.Parent.Config.Collection)
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)
local Collection = require(script.Parent.Parent.Types.Collection)
local Economy = require(script.Parent.Parent.Types.Economy)
local BeastRegistry = require(script.Parent.BeastRegistry)
local EconomyRules = require(script.Parent.EconomyRules)

-- The rarity that no reward asks for.
local LEGENDARY: Beast.Rarity = "Legendary"
local NORMAL: Collection.Form = "Normal"

local CollectionRules = {}

-- The form `entry` counts as: its mutation, or Normal without one. The size does not count.
function CollectionRules.formOf(entry: Economy.PenEntry): Collection.Form
	return entry.mutation or NORMAL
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

-- The whole coins one of `species` in `form` pays the first time it is delivered: FindSeconds of what it
-- makes, without Feeder or passes. Nothing for a species or a form the game does not have.
function CollectionRules.findCoins(species: string, form: string): number
	local mutation = table.find(Beast.Mutations, form :: any)
	if not BeastRegistry.has(species) or (form ~= NORMAL and mutation == nil) then
		return 0
	end
	local entry: Economy.PenEntry =
		{ species = species, mutation = if mutation then Beast.Mutations[mutation] else nil }
	return math.floor(Config.FindSeconds * EconomyRules.beastRate(entry))
end

-- The coins that wait in `due` for `species`, all its forms together; 0 when nothing does.
function CollectionRules.dueCoins(due: Collection.Obtained, species: string): number
	local coins = 0
	for form in due[species] or {} do
		coins += CollectionRules.findCoins(species, form)
	end
	return coins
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
