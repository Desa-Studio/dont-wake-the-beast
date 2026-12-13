--!strict
-- Validate: checks the game's config before the server starts, so broken data stops the boot
-- with a message that names the field instead of failing later in the middle of a trip.
local Beasts = require(script.Parent.Beasts)
local Economy = require(script.Parent.Economy)
local Mutations = require(script.Parent.Mutations)
local Beast = require(script.Parent.Parent.Types.Beast)

-- The biomes the world has, in the order a player reaches them.
local BIOMES = table.freeze({ "Meadow", "Swamp", "Canyon" })
-- The fields of a species that hold text, and those that hold a number above 0.
local TEXT_FIELDS = table.freeze({ "id", "name" })
-- A rarer species has more of each of these than the rarities before it in its biome.
local NUMBER_FIELDS = table.freeze({ "weight", "sleepDrain", "cageDamage", "coinsPerSecond" })
-- The numbers of Config/Economy, every one finite and above 0.
local ECONOMY_FIELDS = table.freeze({
	"PenStart",
	"PenMax",
	"OfflineCapSeconds",
	"SellSeconds",
	"MaxDrawnCoins",
	"CoinsPerDrawnCoin",
	"CoinScaleStep",
	"MaxCoinScale",
	"CollectEverySeconds",
	"CheckpointSeconds",
	"CalmChargesMax",
})

-- Config/Mutations exports the type of one entry; this is the type of the whole table.
type MutationsConfig = { [Beast.Mutation]: Mutations.MutationConfig }

local Validate = {}

-- How a problem names a species: its id, or its place in the list when the id is broken.
local function labelOf(species: { [string]: unknown }, index: number): string
	local id = species.id
	return if type(id) == "string" and id ~= "" then id else `#{index}`
end

local function isPositive(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

-- The problems of one species on its own: each field present and of its type.
local function fieldProblems(species: { [string]: unknown }, label: string): { string }
	local problems = {}
	for _, field in TEXT_FIELDS do
		local value = species[field]
		if type(value) ~= "string" or value == "" then
			table.insert(problems, `species {label}: {field} is missing or not a text`)
		end
	end
	for _, field in NUMBER_FIELDS do
		if not isPositive(species[field]) then
			table.insert(problems, `species {label}: {field} is missing or not a positive number`)
		end
	end
	local coins = species.coinsPerSecond
	if type(coins) == "number" and isPositive(coins) and coins % 1 ~= 0 then
		-- A sale pays SellSeconds of it and the balance stays whole (decision D63).
		table.insert(problems, `species {label}: coinsPerSecond must be a whole number`)
	end
	if not table.find(Beast.Rarities, species.rarity :: any) then
		local list = table.concat(Beast.Rarities, ", ")
		table.insert(problems, `species {label}: rarity is missing or not one of {list}`)
	end
	if not table.find(BIOMES, species.biome :: any) then
		local list = table.concat(BIOMES, ", ")
		local biome = tostring(species.biome)
		table.insert(problems, `species {label}: biome "{biome}" is not one of {list}`)
	end
	return problems
end

-- The problems of `rarer` against `before`, a species of the same biome and a lower rarity.
local function balanceProblems(before: Beast.Species, rarer: Beast.Species): { string }
	local problems = {}
	local fields: { [string]: number } = {
		weight = rarer.weight - before.weight,
		sleepDrain = rarer.sleepDrain - before.sleepDrain,
		cageDamage = rarer.cageDamage - before.cageDamage,
		coinsPerSecond = rarer.coinsPerSecond - before.coinsPerSecond,
	}
	for _, field in NUMBER_FIELDS do
		if fields[field] <= 0 then
			local message = `species {rarer.id} ({rarer.rarity}): {field} must be above that of`
				.. ` {before.id} ({before.rarity})`
			table.insert(problems, message)
		end
	end
	return problems
end

local function append(into: { string }, from: { string })
	table.move(from, 1, #from, #into + 1, into)
end

-- The problems between well-formed species: a repeated id, and a rarer species of a biome that
-- does not have more of each number than every less rare one of that biome.
local function listProblems(valid: { Beast.Species }): { string }
	local problems = {}
	local seen: { [string]: boolean } = {}
	for _, species in valid do
		if seen[species.id] then
			table.insert(problems, `species {species.id}: id is used by more than one species`)
		end
		seen[species.id] = true
	end
	for _, before in valid do
		for _, rarer in valid do
			local lower = table.find(Beast.Rarities, before.rarity) :: number
			local higher = table.find(Beast.Rarities, rarer.rarity) :: number
			if before.biome == rarer.biome and lower < higher then
				append(problems, balanceProblems(before, rarer))
			end
		end
	end
	return problems
end

-- Returns one message per problem of `list`, or an empty list when it has none. Each message
-- starts with `species <id>` (or `species #<place>`) and names the field.
function Validate.species(list: { Beast.Species }): { string }
	local problems = {}
	local valid: { Beast.Species } = {}
	for index, species in list do
		-- Reason: a broken Config breaks the type too; this is where that gets checked.
		local raw = species :: any
		if type(raw) ~= "table" then
			table.insert(problems, `species #{index}: is not a table`)
			continue
		end
		local own = fieldProblems(raw, labelOf(raw, index))
		append(problems, own)
		if #own == 0 then
			table.insert(valid, species)
		end
	end
	append(problems, listProblems(valid))
	return problems
end

-- Returns one message per problem of `mutations`, or an empty list when it has none: each of
-- Beast.Mutations present, its Chance in (0, 1) and its Coins above 1, and the chances adding up
-- to less than 1, so a spawn can come out with no mutation.
function Validate.mutations(mutations: MutationsConfig): { string }
	local problems = {}
	local total = 0
	for _, name in Beast.Mutations do
		-- Reason: a broken Config breaks the type too; this is where that gets checked.
		local entry = mutations[name] :: any
		if type(entry) ~= "table" then
			table.insert(problems, `mutation {name}: is missing`)
			continue
		end
		local chance = entry.Chance
		if isPositive(chance) and chance < 1 then
			total += chance
		else
			table.insert(problems, `mutation {name}: Chance must be above 0 and below 1`)
		end
		if not (isPositive(entry.Coins) and entry.Coins > 1) then
			table.insert(problems, `mutation {name}: Coins must be above 1`)
		end
	end
	if total >= 1 then
		table.insert(problems, "mutations: the chances add up to 1 or more")
	end
	return problems
end

-- Returns one message per problem of `economy`, or an empty list when it has none: every number
-- finite and above 0, and PenStart not above PenMax.
function Validate.economy(economy: Economy.EconomyConfig): { string }
	local problems = {}
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = economy :: any
	for _, field in ECONOMY_FIELDS do
		if not isPositive(raw[field]) then
			table.insert(problems, `economy: {field} is missing or not a positive number`)
		end
	end
	if isPositive(raw.PenStart) and isPositive(raw.PenMax) and raw.PenStart > raw.PenMax then
		table.insert(problems, "economy: PenStart must not be above PenMax")
	end
	return problems
end

-- Returns every problem of the game's config, or an empty list when it has none.
function Validate.all(): { string }
	local problems = Validate.species(Beasts)
	append(problems, Validate.mutations(Mutations))
	append(problems, Validate.economy(Economy))
	return problems
end

-- Throws `Config is invalid:` followed by one problem per line when `problems` has any. Without
-- `problems` it checks the game's own config: the server calls it before it boots.
function Validate.assert(problems: { string }?)
	local found = problems or Validate.all()
	if #found > 0 then
		error(`Config is invalid:\n{table.concat(found, "\n")}`, 2)
	end
end

return Validate
