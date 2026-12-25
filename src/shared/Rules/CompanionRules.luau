--!strict
-- CompanionRules: which beast of a pen follows its player, how it is written and how big it is drawn (spec
-- 007, M1). The key of a companion is `species` or `species:mutation`, as the profile keeps it; an empty
-- one asks for the best of the pen.
local Companions = require(script.Parent.Parent.Config.Companions)
local Beast = require(script.Parent.Parent.Types.Beast)
local Economy = require(script.Parent.Parent.Types.Economy)
local BeastRegistry = require(script.Parent.BeastRegistry)
local EconomyRules = require(script.Parent.EconomyRules)

type PenEntry = Economy.PenEntry

local CompanionRules = {}

-- The key of a companion like `entry`. Its size is not in it: all of them are small.
function CompanionRules.keyOf(entry: PenEntry): string
	local mutation = entry.mutation
	return if mutation then `{entry.species}:{mutation}` else entry.species
end

-- Returns the species and the mutation that `key` names, or nil when the game does not have them.
function CompanionRules.read(key: unknown): (string?, Beast.Mutation?)
	if type(key) ~= "string" then
		return nil, nil
	end
	local parts = string.split(key, ":")
	local species, name = parts[1], parts[2]
	if #parts > 2 or not BeastRegistry.has(species) then
		return nil, nil
	end
	if name == nil then
		return species, nil
	end
	for _, mutation in Beast.Mutations do
		if mutation == name then
			return species, mutation
		end
	end
	return nil, nil
end

-- How `entry` compares with others, what counts most first: its rarity, its mutation and its coins.
local function meritsOf(entry: PenEntry): { number }
	local rarity = table.find(Beast.Rarities, BeastRegistry.get(entry.species).rarity) or 0
	local mutation = if entry.mutation then table.find(Beast.Mutations, entry.mutation) else nil
	return { rarity, mutation or 0, EconomyRules.beastRate(entry) }
end

local function isBetter(merits: { number }, than: { number }): boolean
	for place, merit in merits do
		if merit ~= than[place] then
			return merit > than[place]
		end
	end
	return false
end

-- The beasts of `pen` that are up: the one in the Dream Bed follows nobody.
local function awake(pen: { PenEntry }): { PenEntry }
	local up = {}
	for _, entry in pen do
		if entry.wakesAt == nil then
			table.insert(up, entry)
		end
	end
	return up
end

-- Returns the best beast of `pen`: the rarest, then the one with the rarest mutation and then the one that
-- makes more coins; the first one of those alike. nil for an empty pen.
function CompanionRules.best(pen: { PenEntry }): PenEntry?
	local best: PenEntry?, most: { number } = nil, {}
	for _, entry in pen do
		local merits = meritsOf(entry)
		if best == nil or isBetter(merits, most) then
			best, most = entry, merits
		end
	end
	return best
end

-- Returns the first beast of `pen` with the key `key`, or nil.
function CompanionRules.find(pen: { PenEntry }, key: string): PenEntry?
	for _, entry in pen do
		if CompanionRules.keyOf(entry) == key then
			return entry
		end
	end
	return nil
end

-- Returns the beast of `pen` that follows its player, of those that are up: the one with the key `chosen` or,
-- without it, the best.
function CompanionRules.follower(pen: { PenEntry }, chosen: string): PenEntry?
	local up = awake(pen)
	return CompanionRules.find(up, chosen) or CompanionRules.best(up)
end

-- Returns how many times its size a beast `tall` studs tall is drawn as a companion.
function CompanionRules.scaleFor(tall: number): number
	local share = math.clamp(
		Companions.Share,
		Companions.TallLeast / tall,
		math.max(Companions.TallMost, Companions.TallLeast) / tall
	)
	return math.min(1, share)
end

return CompanionRules
