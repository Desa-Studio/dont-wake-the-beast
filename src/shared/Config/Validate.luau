--!strict
-- Validate: checks the game's config before the server starts, so broken data stops the boot
-- with a message that names the field instead of failing later in the middle of a trip.
local Economy = require(script.Parent.Economy)
local Mutations = require(script.Parent.Mutations)
local Trip = require(script.Parent.Trip)
local Upgrades = require(script.Parent.Upgrades)
local ValidateProgress = require(script.Parent.ValidateProgress)
local ValidateWorld = require(script.Parent.ValidateWorld)
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)

-- The biomes the world has, in the order a player reaches them.
-- Reason: table.find and table.concat take plain strings; this list holds only string literals.
local BIOMES = Biome.Names :: { string }
-- The fields of a species that hold text, and those that hold a number above 0.
local TEXT_FIELDS = table.freeze({ "id", "name" })
-- A rarer species has more of each of these than the rarities before it in its biome.
local NUMBER_FIELDS = table.freeze({ "weight", "sleepDrain", "cageDamage", "coinsPerSecond" })
-- The numbers of Config/Economy, every one finite and above 0.
local ECONOMY_FIELDS = table.freeze({
	"PenStart",
	"PenMax",
	"OfflineCapSeconds",
	"OfflineShare",
	"OfflineFloorSeconds",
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

-- The problems of the prices of upgrade `name`: one whole price above 0 per level, each above the
-- one before.
-- Reason: the entry arrives unchecked, as a broken Config would hand it.
local function priceProblems(name: string, upgrade: { [string]: any }): { string }
	local problems = {}
	-- Reason: a list of prices of a broken Config may hold anything; each one is checked below.
	local prices: { unknown } = if type(upgrade.Prices) == "table"
		then upgrade.Prices :: any
		else {}
	if #prices ~= upgrade.MaxLevel then
		local message = `upgrade {name}: Prices has {#prices} entries, not one per level`
		table.insert(problems, `{message} ({tostring(upgrade.MaxLevel)})`)
	end
	local before = 0
	for level, price in prices do
		local value = if type(price) == "number" then price else 0
		if not (isPositive(value) and value % 1 == 0) then
			local message = `upgrade {name}: the price of level {level} is not a positive whole`
			table.insert(problems, `{message} number`)
			continue
		end
		if value <= before then
			local message = `upgrade {name}: the price of level {level} must be above that of level`
			table.insert(problems, `{message} {level - 1}`)
		end
		before = value
	end
	return problems
end

-- Whether a raw upgrade entry has a Step and a MaxLevel above 0, so its last level can be checked.
-- Reason: the entry arrives unchecked, as a broken Config would hand it.
local function sized(upgrade: any): boolean
	return type(upgrade) == "table" and isPositive(upgrade.Step) and isPositive(upgrade.MaxLevel)
end

-- The problems of what the last levels give: the pen reaches PenMax, the Calm charges stay within
-- CalmChargesMax and Soft Grip slows the sleep bar by less than all of it, so the bar never stops
-- while carrying. An upgrade whose numbers are broken is skipped here.
-- Reason: the entries arrive unchecked, as a broken Config would hand them.
local function capacityProblems(upgrades: any, economy: Economy.EconomyConfig): { string }
	local problems = {}
	local pen, calmKit, softGrip = upgrades.Pen, upgrades.CalmKit, upgrades.SoftGrip
	if sized(pen) and economy.PenStart + pen.Step * pen.MaxLevel ~= economy.PenMax then
		local rule = "PenStart + Pen.Step * Pen.MaxLevel must be PenMax"
		local got = economy.PenStart + pen.Step * pen.MaxLevel
		table.insert(problems, `upgrades: {rule} ({economy.PenMax}), got {got}`)
	end
	local charges = if sized(calmKit) then Trip.CalmCharges + calmKit.Step * calmKit.MaxLevel else 0
	if charges > economy.CalmChargesMax then
		local rule =
			"CalmCharges + CalmKit.Step * CalmKit.MaxLevel must not be above CalmChargesMax"
		table.insert(problems, `upgrades: {rule} ({economy.CalmChargesMax}), got {charges}`)
	end
	local grip = if sized(softGrip) then softGrip.Step * softGrip.MaxLevel else 0
	if grip >= 1 then
		local rule = "SoftGrip.Step * SoftGrip.MaxLevel must be below 1"
		table.insert(problems, `upgrades: {rule}, got {grip}`)
	end
	return problems
end

-- Returns one message per problem of `upgrades`, or an empty list when it has none: one whole,
-- growing price per level of each upgrade; the last Pen level reaching `economy.PenMax`; the last
-- Calm Kit level not above `economy.CalmChargesMax`; and the last Soft Grip level below 1.
function Validate.upgrades(
	upgrades: Upgrades.UpgradesConfig,
	economy: Economy.EconomyConfig
): { string }
	local problems = {}
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = upgrades :: any
	for _, name in EconomyTypes.UpgradeNames do
		local upgrade = raw[name]
		if type(upgrade) ~= "table" then
			table.insert(problems, `upgrade {name}: is missing`)
			continue
		end
		append(problems, priceProblems(name, upgrade))
	end
	append(problems, capacityProblems(raw, economy))
	return problems
end

-- Returns every problem of the game's config, or an empty list when it has none.
function Validate.all(): { string }
	local problems = Validate.species(ValidateWorld.allSpecies())
	append(problems, Validate.mutations(Mutations))
	append(problems, Validate.economy(Economy))
	append(problems, Validate.upgrades(Upgrades, Economy))
	append(problems, ValidateProgress.all())
	append(problems, ValidateWorld.all())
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
