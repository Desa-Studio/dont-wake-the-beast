--!strict
-- ValidateShop: checks the shop, the escape window and the tutorial before the server starts. An
-- id of 0 is fine: that row is not for sale yet in that game (decision D85). ValidateProgress.all calls `all`.
local Beasts = require(script.Parent.Beasts)
local Shop = require(script.Parent.Shop)
local Trip = require(script.Parent.Trip)
local Tutorial = require(script.Parent.Tutorial)
local ShopTypes = require(script.Parent.Parent.Types.Shop)

-- Reason: compared with names read from a table; these lists hold only string literals.
local PRODUCT_KEYS = ShopTypes.ProductKeys :: { string }
local PASS_KEYS = ShopTypes.PassKeys :: { string }
-- The packs from the smallest to the largest, and what grows from each one to the next.
local PACKS: { ShopTypes.CoinPack } = { "CoinsSmall", "CoinsMedium", "CoinsLarge" }
table.freeze(PACKS)
local PACK_FIELDS = table.freeze({ "Seconds", "Floor", "Share" })
-- The id of a row in the test game and in the real one.
local ID_FIELDS = table.freeze({ "TestId", "LiveId" })
local ROW_TEXTS = table.freeze({ "DisplayName", "EffectText", "Icon" })
-- The numbers of Config/Shop that only have to be finite and above 0.
local POSITIVE_FIELDS = table.freeze({
	"CoinsPass",
	"VipCoinsBonus",
	"AutoCollectSeconds",
	"PassCheckSeconds",
	"PassRetrySeconds",
	"PassReadSeconds",
	"PassPendingSeconds",
	"PassConfirmSeconds",
	"PassStraySeconds",
	"PromptBusySeconds",
	"JoinWaitSeconds",
	"PriceWaitSeconds",
	"MaxPurchaseIds",
})
local ALONG_FIELDS = { "FirstAlong", "SecondAlong", "RareAlong", "GoldenAlong" }
local SPECIES_FIELDS = table.freeze({ "FirstSpecies", "SecondSpecies", "RareSpecies" })
local TIME_FIELDS = table.freeze({ "TrainSeconds", "CheckSeconds", "GoldenSeconds", "GoldenNear" })

local ValidateShop = {}

local function isPositive(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

local function append(into: { string }, from: { string })
	table.move(from, 1, #from, #into + 1, into)
end

-- Adds to `problems` one line per name of `fields` that `config` does not hold as a finite number
-- above 0.
-- Reason: the config arrives unchecked, as a broken Config would hand it.
local function checkPositive(problems: { string }, label: string, config: any, fields: { string })
	for _, field in fields do
		if not isPositive(config[field]) then
			table.insert(problems, `{label}: {field} is missing or not a positive number`)
		end
	end
end

-- The problems of one product or pass, named `label` in a message.
-- Reason: the row arrives unchecked, as a broken Config would hand it.
local function rowProblems(row: any, label: string): { string }
	if type(row) ~= "table" then
		return { `{label}: is not a table` }
	end
	local problems = {}
	for _, field in ID_FIELDS do
		local id = row[field]
		if type(id) ~= "number" or id % 1 ~= 0 or id < 0 or id == math.huge then
			table.insert(problems, `{label}: {field} must be a whole number of 0 or more`)
		end
	end
	for _, field in ROW_TEXTS do
		if type(row[field]) ~= "string" or row[field] == "" then
			table.insert(problems, `{label}: {field} is missing or not a text`)
		end
	end
	if not isPositive(row.PlannedRobux) or row.PlannedRobux % 1 ~= 0 then
		table.insert(problems, `{label}: PlannedRobux is missing or not a positive whole number`)
	end
	return problems
end

-- The problems of the ids of `rows`: one above 0 in two rows, or in the two games.
-- Reason: the rows arrive unchecked, as a broken Config would hand them.
local function sharedIds(rows: any, keys: { string }, kind: string): { string }
	local problems = {}
	local owners: { [number]: { key: string, field: string } } = {}
	for _, key in keys do
		for _, field in ID_FIELDS do
			local id = if type(rows[key]) == "table" then rows[key][field] else nil
			if not isPositive(id) then
				continue
			end
			local owner = owners[id]
			if owner then
				local other = `{owner.key} ({owner.field})`
				table.insert(problems, `shop: the {kind}s {other} and {key} share the {field} {id}`)
			end
			owners[id] = { key = key, field = field }
		end
	end
	return problems
end

-- The problems of `rows`, all products or all passes: a key that is not one of `keys`, a broken
-- row and an id above 0 in two rows. `kind` names them in a message.
-- Reason: the rows arrive unchecked, as a broken Config would hand them.
local function rowsProblems(rows: any, keys: { string }, kind: string): { string }
	if type(rows) ~= "table" then
		return { `shop: there is no table of the rows of each {kind}` }
	end
	local problems = {}
	for key in rows do
		if not table.find(keys, key) then
			table.insert(problems, `shop: nothing sells the {kind} {tostring(key)}`)
		end
	end
	for _, key in keys do
		local row = rows[key]
		if row ~= nil then
			append(problems, rowProblems(row, `shop: {kind} {key}`))
		end
	end
	append(problems, sharedIds(rows, keys, kind))
	return problems
end

-- The problems of the coin packs: each number finite, above 0 and above that of the pack before,
-- and Share at most 1.
-- Reason: the packs arrive unchecked, as a broken Config would hand them.
local function packProblems(packs: any): { string }
	local problems = {}
	local rows = if type(packs) == "table" then packs else {}
	for _, field in PACK_FIELDS do
		local before = 0
		for _, key in PACKS do
			local value = if type(rows[key]) == "table" then rows[key][field] else nil
			if not isPositive(value) then
				table.insert(problems, `shop: pack {key}: {field} is not a positive number`)
				continue
			end
			if value <= before then
				table.insert(
					problems,
					`shop: pack {key}: {field} must be above that of the one before`
				)
			end
			if field == "Share" and value > 1 then
				table.insert(problems, `shop: pack {key}: Share must be at most 1`)
			end
			before = value
		end
	end
	return problems
end

-- Returns one message per problem of `config`, or an empty list when it has none: a row for each
-- product, no row without a key, no id twice among the products or among the passes, packs that
-- grow, every number finite and above 0, and a grace no shorter than the time between two reads of
-- the passes. A pass may have no row: VIP can be left out (cut `vip`).
function ValidateShop.shop(config: Shop.ShopConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = rowsProblems(raw.Products, PRODUCT_KEYS, "product")
	append(problems, rowsProblems(raw.Passes, PASS_KEYS, "pass"))
	for _, key in PRODUCT_KEYS do
		if type(raw.Products) == "table" and raw.Products[key] == nil then
			table.insert(problems, `shop: product {key}: has no row`)
		end
	end
	append(problems, packProblems(raw.Packs))
	checkPositive(problems, "shop", raw, POSITIVE_FIELDS)
	local pending, confirm = raw.PassPendingSeconds, raw.PassConfirmSeconds
	if isPositive(pending) and isPositive(confirm) and pending <= confirm then
		table.insert(problems, "shop: PassPendingSeconds must be above PassConfirmSeconds")
	end
	return problems
end

-- Returns one message per problem of the escape window in `config`, or an empty list when it has
-- none: 0 < EscapeWindowSeconds < EscapeWindowMaxSeconds, FreeSecondChances whole and of 0 or more, and a
-- SecondChanceSleep that leaves the beast asleep, above RestlessAt and up to SleepMax.
function ValidateShop.escape(config: Trip.TripConfig): { string }
	local problems = {}
	local open, longest = config.EscapeWindowSeconds, config.EscapeWindowMaxSeconds
	if not (isPositive(open) and isPositive(longest) and open < longest) then
		table.insert(
			problems,
			"trip: EscapeWindowSeconds must be above 0 and below EscapeWindowMaxSeconds"
		)
	end
	local free = config.FreeSecondChances
	if type(free) ~= "number" or free < 0 or free % 1 ~= 0 then
		table.insert(problems, "trip: FreeSecondChances must be a whole number of 0 or more")
	end
	local sleep = config.SecondChanceSleep
	if not (isPositive(sleep) and sleep > config.RestlessAt and sleep <= config.SleepMax) then
		table.insert(
			problems,
			"trip: SecondChanceSleep must be above RestlessAt and up to SleepMax"
		)
	end
	return problems
end

-- Returns one message per problem of `config`, or an empty list when it has none: both species in
-- Config/Beasts, and its times finite and above 0.
function ValidateShop.tutorial(config: Tutorial.TutorialConfig): { string }
	-- Reason: a broken Config breaks the type too; this is where that gets checked.
	local raw = config :: any
	local problems = {}
	local known: { [string]: true } = {}
	for _, species in Beasts do
		known[species.id] = true
	end
	for _, field in SPECIES_FIELDS do
		local id = raw[field]
		if type(id) ~= "string" or not known[id] then
			table.insert(problems, `tutorial: {field} is the unknown species "{tostring(id)}"`)
		end
	end
	checkPositive(problems, "tutorial", raw, TIME_FIELDS)
	for _, field in ALONG_FIELDS do
		local along = raw[field]
		if not (type(along) == "number" and along > 0 and along < 1) then
			table.insert(problems, `tutorial: {field} is {tostring(along)}, not between 0 and 1`)
		end
	end
	return problems
end

-- Returns every problem of the game's own shop, escape window and tutorial, or an empty list.
function ValidateShop.all(): { string }
	local problems = ValidateShop.shop(Shop)
	append(problems, ValidateShop.escape(Trip))
	append(problems, ValidateShop.tutorial(Tutorial))
	return problems
end

return ValidateShop
