--!strict
-- ValidateFinish: checks the sizes of the beasts, the rewards of the collection, the numbers of the
-- effects and the leaderboard before the server starts (decisions D95, D96, D98 and D140).
-- ValidateProgress.all calls `all`.
local BiomePrices = require(script.Parent.BiomePrices)
local Biomes = require(script.Parent.Biomes)
local Collection = require(script.Parent.Collection)
local Effects = require(script.Parent.Effects)
local Leaderboard = require(script.Parent.Leaderboard)
local Sizes = require(script.Parent.Sizes)
local World = require(script.Parent.World)
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)

-- Reason: compared with names read from a table; these lists hold only string literals.
local SIZE_NAMES = Beast.Sizes :: { string }
local BIOME_NAMES = Biome.Names :: { string }
local SIZE_FIELDS = table.freeze({ "Chance", "Weight", "Coins" })
-- What a large beast has more of than a normal one.
local LARGE_FIELDS = table.freeze({ "Weight", "Coins" })
-- The numbers of Config/Effects that only have to be finite and above 0.
local EFFECT_FIELDS = table.freeze({
	"LowQualityMax",
	"WarmupSeconds",
	"SlowFrameSeconds",
	"SlowSeconds",
	"AverageSeconds",
	"HitchSeconds",
})
local LEADERBOARD_FIELDS = table.freeze({ "SaveSeconds", "ShowSeconds", "AnswerSeconds" })
-- The longest name of a DataStore, in characters.
local NAME_MAX = 50
-- The last whole number that Luau tells from the next one.
local LAST_WHOLE = 2 ^ 53

local ValidateFinish = {}

local function isPositive(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

local function append(into: { string }, from: { string })
	table.move(from, 1, #from, #into + 1, into)
end

-- Adds to `problems` one line per name of `fields` that `row` does not hold as a finite number above
-- 0. Returns whether it added none.
-- Reason: the row arrives unchecked, as a broken Config would hand it.
local function checkPositive(
	problems: { string },
	label: string,
	row: any,
	fields: { string }
): boolean
	local before = #problems
	for _, field in fields do
		if not isPositive(row[field]) then
			table.insert(problems, `{label}: {field} is missing or not a positive number`)
		end
	end
	return #problems == before
end

-- Returns one message per problem of `config`, or an empty list when it has none: a row for each
-- size and for nothing else, its three numbers above 0, chances that leave room for normal beasts
-- and a large one that weighs and pays more than a normal one.
function ValidateFinish.sizes(config: { [Beast.Size]: Sizes.SizeConfig }): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = {}
	for name in raw do
		if not table.find(SIZE_NAMES, name) then
			table.insert(problems, `sizes: there is no size {tostring(name)}`)
		end
	end
	local chances, areComplete = 0, true
	for _, name in SIZE_NAMES do
		local row = raw[name]
		if type(row) ~= "table" then
			table.insert(problems, `sizes: {name} has no row`)
			areComplete = false
		elseif checkPositive(problems, `sizes: {name}`, row, SIZE_FIELDS) then
			chances += row.Chance
		else
			areComplete = false
		end
	end
	if not areComplete then
		return problems
	end
	if chances >= 1 then
		table.insert(problems, `sizes: Chance adds up to {chances}, which leaves no normal beast`)
	end
	for _, field in LARGE_FIELDS do
		if raw.Large[field] <= 1 then
			table.insert(problems, `sizes: Large: {field} must be above 1, that of a normal beast`)
		end
	end
	return problems
end

-- Returns one message per problem of `config`, or an empty list when it has none: each biome of
-- `order` has a reward, a whole number above 0, above that of the biome before and below what the
-- next one costs, so that a reward never opens it by itself; and no reward of an unknown biome. A
-- reward of a biome that `order` lacks is fine: the biome was cut.
function ValidateFinish.collection(
	config: Collection.CollectionConfig,
	order: { string },
	prices: { [string]: number }
): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local rewards = (config :: any).Rewards
	if type(rewards) ~= "table" then
		return { "collection: Rewards is not a table" }
	end
	local problems = {}
	for name in rewards do
		if not table.find(BIOME_NAMES, name) then
			table.insert(problems, `collection: there is no biome {tostring(name)}`)
		end
	end
	local before = 0
	for index, biome in order do
		local reward, nextBiome = rewards[biome], order[index + 1]
		local nextPrice = if nextBiome then prices[nextBiome] else nil
		if not isPositive(reward) or reward % 1 ~= 0 then
			table.insert(
				problems,
				`collection: the reward of {biome} is missing or not a positive whole number`
			)
			continue
		end
		if reward <= before then
			table.insert(
				problems,
				`collection: the reward of {biome} must be above that of {order[index - 1]}`
			)
		end
		if nextPrice and reward >= nextPrice then
			table.insert(
				problems,
				`collection: the reward of {biome} must be below the price of {nextBiome}`
			)
		end
		before = reward
	end
	return problems
end

-- Returns one message per problem of `config`, or an empty list when it has none: every number
-- finite and above 0, a hitch longer than a slow frame and marks of Speed that grow.
function ValidateFinish.effects(config: Effects.EffectsConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = {}
	checkPositive(problems, "effects", raw, EFFECT_FIELDS)
	local hitch, slow = raw.HitchSeconds, raw.SlowFrameSeconds
	if isPositive(hitch) and isPositive(slow) and hitch <= slow then
		table.insert(problems, "effects: HitchSeconds must be above SlowFrameSeconds")
	end
	if type(raw.SpeedMarks) ~= "table" then
		table.insert(problems, "effects: SpeedMarks is not a list")
		return problems
	end
	local before = 0
	for index, mark in raw.SpeedMarks do
		if not isPositive(mark) or mark <= before then
			table.insert(problems, `effects: SpeedMarks[{index}] must be a number above {before}`)
			continue
		end
		before = mark
	end
	return problems
end

-- Returns one message per problem of `config`, or an empty list when it has none: times above 0, a
-- highest score that Luau counts to one by one, and a name and a key that Roblox takes, the key with
-- the UserId in it.
function ValidateFinish.leaderboard(config: Leaderboard.LeaderboardConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = {}
	checkPositive(problems, "leaderboard", raw, LEADERBOARD_FIELDS)
	local most = raw.MaxScore
	if not (isPositive(most) and most % 1 == 0 and most <= LAST_WHOLE) then
		table.insert(problems, "leaderboard: MaxScore must be a whole number from 1 to 2^53")
	end
	local name = raw.StoreName
	if type(name) ~= "string" or name == "" or #name > NAME_MAX then
		table.insert(problems, `leaderboard: StoreName must have 1 to {NAME_MAX} characters`)
	end
	-- `%d` once and no other `%`, so that nothing but the UserId fills it.
	local key = raw.KeyFormat
	local _, marks = string.gsub(tostring(key), "%%", "")
	if type(key) ~= "string" or marks ~= 1 or not string.find(key, "%d", 1, true) then
		table.insert(problems, "leaderboard: KeyFormat must have one %d, for the UserId")
	end
	return problems
end

-- Returns every problem of the game's own sizes, rewards, effects and leaderboard, or an empty
-- list.
function ValidateFinish.all(): { string }
	local order = {}
	for _, biome in World.BiomeOrder do
		if Biomes[biome] then
			table.insert(order, biome)
		end
	end
	local problems = ValidateFinish.sizes(Sizes)
	append(problems, ValidateFinish.collection(Collection, order, BiomePrices))
	append(problems, ValidateFinish.effects(Effects))
	append(problems, ValidateFinish.leaderboard(Leaderboard))
	return problems
end

return ValidateFinish
