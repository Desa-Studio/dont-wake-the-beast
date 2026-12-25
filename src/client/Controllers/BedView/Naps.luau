--!strict
-- Naps: what the server says of the bed of a plot, on its model: who sleeps in it as it lay down
-- (`NapSpecies`, `NapMutation`, `NapSize`), the size it wakes up with (`NapGrown`, nothing for a normal one) and
-- when (`NapUntil`, on the shared clock). When they go once the hour came, the beast slept to the end.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)

local ATTRIBUTES = { "NapSpecies", "NapMutation", "NapSize", "NapGrown", "NapUntil", "OwnerUserId" }
table.freeze(ATTRIBUTES)

local Naps = {}

-- The attributes of a plot that change what its bed shows.
Naps.Attributes = ATTRIBUTES

local function text(model: Model, name: string): string?
	local value = model:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

local function number(model: Model, name: string): number?
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- Who owns the plot of `model`, or nil when it is free.
function Naps.ownerOf(model: Model): number?
	return number(model, "OwnerUserId")
end

-- The nap the server shows on `model`, or nil without one.
function Naps.of(model: Model): BedRules.Nap?
	local species, wakesAt = text(model, "NapSpecies"), number(model, "NapUntil")
	if species == nil or wakesAt == nil then
		return nil
	end
	return {
		species = species,
		mutation = text(model, "NapMutation"),
		size = text(model, "NapSize"),
		grown = text(model, "NapGrown"),
		wakesAt = wakesAt,
	}
end

-- Whether both are the same nap, or none.
function Naps.isSame(one: BedRules.Nap?, other: BedRules.Nap?): boolean
	if one == nil or other == nil then
		return one == other
	end
	return one.species == other.species
		and one.mutation == other.mutation
		and one.size == other.size
		and one.grown == other.grown
		and one.wakesAt == other.wakesAt
end

return Naps
