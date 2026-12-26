--!strict
-- Shapes: reads the economy state that crossed the wire into the types of Types/Economy, or
-- returns nil when a value does not have that shape.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Sizes = require(ReplicatedStorage.Shared.Config.Sizes)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

type PenEntry = Economy.PenEntry

-- Reason: Config/Upgrades is a record of the six upgrades; read here by their names.
local UPGRADES = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }

local Shapes = {}

-- Whether `value` is a finite number of 0 or more.
function Shapes.isAmount(value: unknown): boolean
	return type(value) == "number" and value == value and value >= 0 and value ~= math.huge
end

-- Reads one beast of a pen as an entry, or returns nil when it is not one this client knows.
function Shapes.entryOf(value: unknown): PenEntry?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local species, mutation, size = fields.species, fields.mutation, fields.size
	local wakesAt = fields.wakesAt
	if type(species) ~= "string" or not BeastRegistry.has(species) then
		return nil
	end
	-- Reason: Config/Mutations is keyed by mutation name; an unknown string finds nothing.
	local mutations = Mutations :: { [string]: unknown }
	if mutation ~= nil and (type(mutation) ~= "string" or mutations[mutation] == nil) then
		return nil
	end
	-- Reason: Config/Sizes is keyed by size name; an unknown string finds nothing.
	local sizes = Sizes :: { [string]: unknown }
	if size ~= nil and (type(size) ~= "string" or sizes[size] == nil) then
		return nil
	end
	if wakesAt ~= nil and not Shapes.isAmount(wakesAt) then
		return nil
	end
	-- Reason: species is known, and mutation, size and the hour are nil or good ones, checked above.
	return table.freeze({
		species = species,
		mutation = mutation :: any,
		size = size :: any,
		wakesAt = wakesAt :: any,
	})
end

-- Reads the beast that woke up in the Dream Bed, or returns nil when it is not one.
function Shapes.wokeOf(value: unknown): Economy.Woke?
	local entry = Shapes.entryOf(value)
	-- Reason: entryOf only takes a table.
	local number = if entry then (value :: { [string]: unknown }).number else nil
	if entry == nil or not Shapes.isAmount(number) then
		return nil
	end
	return table.freeze({
		species = entry.species,
		mutation = entry.mutation,
		size = entry.size,
		number = number :: any,
	})
end

-- Reads the pen state as a list of entries, or returns nil when it is not one. No state is none.
function Shapes.entriesOf(value: unknown): { PenEntry }?
	if value == nil then
		return {}
	end
	if type(value) ~= "table" then
		return nil
	end
	local entries: { PenEntry } = {}
	-- Reason: a list of tables, each read by entryOf before it is kept.
	for index, item in value :: { [unknown]: unknown } do
		local entry = Shapes.entryOf(item)
		if type(index) ~= "number" or entry == nil then
			return nil
		end
		entries[index] = entry
	end
	return entries
end

-- Reads the upgrades state as a level per upgrade, or returns nil when it is not one.
function Shapes.levelsOf(value: unknown): Economy.UpgradeLevels?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each level is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local read: { [string]: number } = {}
	for _, name in Economy.UpgradeNames do
		local level = fields[name]
		if type(level) ~= "number" or level % 1 ~= 0 or level < 0 then
			return nil
		end
		if level > UPGRADES[name].MaxLevel then
			return nil
		end
		read[name] = level
	end
	-- Reason: `read` holds one whole level in range for every upgrade name.
	return read :: any
end

-- Reads how long the player was away and what the pen made, or returns nil when it is not that.
function Shapes.absenceOf(value: unknown): Economy.Absence?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local isMost, isPartial = fields.isMost, fields.isPartial
	if not (Shapes.isAmount(fields.coins) and Shapes.isAmount(fields.seconds)) then
		return nil
	end
	if type(isMost) ~= "boolean" or (isPartial ~= nil and type(isPartial) ~= "boolean") then
		return nil
	end
	-- Reason: both are finite numbers of 0 or more, checked above.
	local coins, seconds = fields.coins :: any, fields.seconds :: any
	return table.freeze({
		coins = coins,
		seconds = seconds,
		isMost = isMost,
		isPartial = isPartial :: boolean?,
	})
end

-- Reads the coins on the pen as value, instant and rate, or returns nil when it is not that.
function Shapes.uncollectedOf(value: unknown): Economy.Uncollected?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	if
		not (
			Shapes.isAmount(fields.value)
			and Shapes.isAmount(fields.at)
			and Shapes.isAmount(fields.rate)
		)
	then
		return nil
	end
	-- Reason: value, at and rate are finite numbers of 0 or more, checked above.
	return table.freeze({
		value = fields.value :: any,
		at = fields.at :: any,
		rate = fields.rate :: any,
	})
end

return Shapes
