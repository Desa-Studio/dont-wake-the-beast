--!strict
-- ProfileRules: what a new profile holds, how a saved one is brought to the current version and
-- what a profile must hold before any service plays with it.
local Rebirth = require(script.Parent.Parent.Config.Rebirth)
local Upgrades = require(script.Parent.Parent.Config.Upgrades)
local Beast = require(script.Parent.Parent.Types.Beast)
local Biome = require(script.Parent.Parent.Types.Biome)
local Economy = require(script.Parent.Parent.Types.Economy)
local Profile = require(script.Parent.Parent.Types.Profile)
local BeastRegistry = require(script.Parent.BeastRegistry)

type Profile = Profile.Profile

-- Reason: a profile as some version saved it; only that version's migration knows its fields.
type Saved = { [string]: any }

-- The steps between versions, each under the version it starts from.
export type Migrations = { [number]: (saved: Saved) -> () }

local CURRENT_VERSION = 5

-- The steps of the tutorial (decision D90): a profile with all of them does not see it.
local TUTORIAL_STEPS = 6

-- Reason: read by the names of Types/Economy.UpgradeNames; its type UpgradesConfig has one field
-- for each of them.
local UPGRADES_BY_NAME = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }

-- Returns every upgrade at level 0, in a new table on every call.
local function noUpgrades(): Economy.UpgradeLevels
	return { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
end

-- Sets the fields of `added` that `saved` does not have.
local function addMissing(saved: Saved, added: Saved)
	for field, value in added do
		if saved[field] == nil then
			saved[field] = value
		end
	end
end

-- Version 2 adds the coins, the coins left on the pen and the upgrades (decision D64). Each field
-- is set only when it is missing, and the beasts are never touched, so running it twice changes
-- nothing.
local function toVersion2(saved: Saved)
	addMissing(saved, { coins = 0, uncollected = 0, settledAt = 0, upgrades = noUpgrades() })
end

-- Version 3 adds the Speed trained, the rebirths done and the end of the Energy Drink (decision
-- D74). Each field is set only when it is missing and nothing of version 2 is touched, so running
-- it twice changes nothing. The carts are not saved: they follow from the rebirths.
local function toVersion3(saved: Saved)
	addMissing(saved, { speed = 0, rebirths = 0, drinkUntil = 0 })
end

-- Version 4 adds the biomes bought and whether the cart was left broken (decision D79). Each field
-- is set only when it is missing and nothing of version 3 is touched, so running it twice changes
-- nothing. A parked cart is not saved: the cart comes out hitched on the next load.
local function toVersion4(saved: Saved)
	addMissing(saved, { biomes = {}, cartBroken = false })
end

-- Whether `value` is a number above 0. A field of another type is not: the checks after the
-- migrations name it.
local function isAboveZero(value: unknown): boolean
	return type(value) == "number" and value > 0
end

-- Whether a version 4 profile played: it has beasts, coins in the balance or on the pen, Speed,
-- rebirths or an upgrade: whoever sold every beast and spent every coin still has what they bought.
local function hasPlayed(saved: Saved): boolean
	if type(saved.beasts) == "table" and next(saved.beasts) ~= nil then
		return true
	end
	for _, field in { "rebirths", "speed", "coins", "uncollected" } do
		if isAboveZero(saved[field]) then
			return true
		end
	end
	if type(saved.upgrades) == "table" then
		for _, level in saved.upgrades do
			if isAboveZero(level) then
				return true
			end
		end
	end
	return false
end

-- Version 5 adds the Speed step bought, the Second Chances saved, the tutorial and the receipts
-- granted (decision D92). Each field is set only when it is missing and nothing of version 4 is
-- touched, so running it twice changes nothing. Whoever already played has the tutorial done.
local function toVersion5(saved: Saved)
	addMissing(saved, {
		speedStep = 0,
		secondChances = 0,
		tutorialStep = if hasPlayed(saved) then TUTORIAL_STEPS else 0,
		purchaseIds = {},
	})
end

-- MIGRATIONS[n] turns, in place, a profile of version n into one of version n + 1. A change of
-- the profile adds its step here, raises CURRENT_VERSION, and comes with a test and with a
-- fixture of version n in tests/fixtures.
local MIGRATIONS: Migrations =
	{ [1] = toVersion2, [2] = toVersion3, [3] = toVersion4, [4] = toVersion5 }
table.freeze(MIGRATIONS)

local ProfileRules = {}

ProfileRules.CURRENT_VERSION = CURRENT_VERSION

-- Returns the profile of a player who has never played, in a new table on every call.
-- `createdAt` is 0 until `markCreated` sets it: the template is built once, before any player.
function ProfileRules.template(): Profile
	return {
		version = CURRENT_VERSION,
		createdAt = 0,
		beasts = {},
		coins = 0,
		uncollected = 0,
		settledAt = 0,
		upgrades = noUpgrades(),
		speed = 0,
		rebirths = 0,
		drinkUntil = 0,
		biomes = {},
		cartBroken = false,
		speedStep = 0,
		secondChances = 0,
		tutorialStep = 0,
		purchaseIds = {},
	}
end

-- Returns the steps of `migrations` that take a profile from `version` to CURRENT_VERSION, in
-- order. Throws when there is no such path.
local function stepsFrom(version: unknown, migrations: Migrations): { (saved: Saved) -> () }
	if type(version) ~= "number" or version % 1 ~= 0 then
		error(`ProfileRules: the profile has no usable version ({tostring(version)})`)
	end
	if version > CURRENT_VERSION then
		error(
			`ProfileRules: version {version} is newer than {CURRENT_VERSION}, the one of this server`
		)
	end
	local steps = {}
	for from = version, CURRENT_VERSION - 1 do
		local step = migrations[from]
		if not step then
			error(`ProfileRules: no migration from version {from}`)
		end
		table.insert(steps, step)
	end
	return steps
end

-- Returns a copy of `saved` that shares no table with it. Saved data is a tree, never a cycle.
-- Reason: saved data holds lists and records alike, with keys and values of any type.
local function deepCopy(saved: { [any]: any }): { [any]: any }
	local copy = {}
	for key, value in saved do
		copy[key] = if type(value) == "table" then deepCopy(value) else value
	end
	return copy
end

-- Fills the keys `draft` lacks from `template`, at every depth where both hold a table, as the
-- store's own Reconcile does. Never overwrites what was saved.
local function fill(draft: Saved, template: Saved)
	for key, default in template do
		local saved = draft[key]
		if saved == nil then
			draft[key] = if type(default) == "table" then deepCopy(default) else default
		elseif type(saved) == "table" and type(default) == "table" then
			fill(saved, default)
		end
	end
end

-- Whether `value` is a number that is neither infinite nor NaN.
local function isFinite(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

-- Adds to `problems` one line per upgrade whose level is not a whole number from 0 to its maximum.
local function checkUpgrades(levels: unknown, problems: { string })
	if type(levels) ~= "table" then
		table.insert(problems, "upgrades is not a table")
		return
	end
	-- Reason: saved data, read by the names of the upgrades.
	local saved = levels :: { [string]: unknown }
	for _, name in Economy.UpgradeNames do
		local level, max = saved[name], UPGRADES_BY_NAME[name].MaxLevel
		local whole = isFinite(level) and (level :: number) % 1 == 0
		if not whole or (level :: number) < 0 or (level :: number) > max then
			local problem =
				`upgrades.{name} is {tostring(level)}, not a whole number from 0 to {max}`
			table.insert(problems, problem)
		end
	end
end

-- Whether `value` is a list: it holds exactly the positions 1 to its length. A hole or another key
-- would hide an entry from whoever walks it in order.
local function isList(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local keys = 0
	for _ in value do
		keys += 1
	end
	return keys == #value
end

-- Adds to `problems` one line per beast of the pen that is not a known species with a known
-- mutation or none.
local function checkBeasts(beasts: unknown, problems: { string })
	if type(beasts) ~= "table" then
		table.insert(problems, "beasts is not a table")
		return
	end
	if not isList(beasts) then
		table.insert(problems, "beasts is not a list")
		return
	end
	-- Reason: saved data, read entry by entry.
	for index, beast in beasts :: { [unknown]: any } do
		local at = `beasts[{tostring(index)}]`
		if type(beast) ~= "table" then
			table.insert(problems, `{at} is not a beast`)
		elseif type(beast.species) ~= "string" then
			table.insert(problems, `{at} has no species`)
		elseif not BeastRegistry.has(beast.species) then
			table.insert(problems, `{at} is of the unknown species "{beast.species}"`)
		elseif beast.mutation ~= nil and not table.find(Beast.Mutations, beast.mutation) then
			table.insert(problems, `{at} has the unknown mutation "{tostring(beast.mutation)}"`)
		end
	end
end

-- Adds to `problems` one line per biome bought that no player buys (the first, or a name
-- Types/Biome lacks), that is there twice or that comes without the one before it. A biome this
-- server does not have is fine: the profile keeps it for one that does (decision D79).
local function checkBiomes(biomes: unknown, problems: { string })
	if not isList(biomes) then
		table.insert(problems, "biomes is not a list")
		return
	end
	-- Reason: saved data, checked to be a list above and read entry by entry.
	local bought = biomes :: { any }
	for at, name in bought do
		local index = table.find(Biome.Names, name)
		if index == nil or index == 1 then
			table.insert(problems, `biomes has "{tostring(name)}", which nobody buys`)
		elseif table.find(bought, name) ~= at then
			table.insert(problems, `biomes has {name} twice`)
		elseif index > 2 and not table.find(bought, Biome.Names[index - 1]) then
			table.insert(problems, `biomes has {name} without {Biome.Names[index - 1]}`)
		end
	end
end

-- The fields that hold a finite number of 0 or more: the Speed, and the times and amounts of coins.
local AMOUNTS = { "coins", "uncollected", "settledAt", "speed", "drinkUntil" }
table.freeze(AMOUNTS)

-- Adds to `problems` one line per amount that is not a finite number of 0 or more, then one if
-- `coins` is not whole (a rebirth pays the whole balance, and Wallet.change throws on a delta
-- that is not whole) or `rebirths` is not a whole number from 0 to the last rebirth of
-- Config.Rebirth.
local function checkNumbers(profile: Profile, problems: { string })
	-- Reason: the fields are read by name, as numbers whatever was saved.
	local saved = profile :: any
	for _, field in AMOUNTS do
		local value = saved[field]
		if not isFinite(value) or value < 0 then
			table.insert(problems, `{field} is {tostring(value)}, not a finite number of 0 or more`)
		end
	end
	if isFinite(saved.coins) and saved.coins >= 0 and saved.coins % 1 ~= 0 then
		table.insert(problems, `coins is {tostring(saved.coins)}, not a whole number`)
	end
	local rebirths, last = saved.rebirths, #Rebirth.Steps
	if not isFinite(rebirths) or rebirths % 1 ~= 0 or rebirths < 0 or rebirths > last then
		local problem = `rebirths is {tostring(rebirths)}, not a whole number from 0 to {last}`
		table.insert(problems, problem)
	end
end

-- Returns one line per problem of `profile`, empty when it has none: upgrade levels that are not
-- whole numbers in their range, amounts (coins, uncollected coins, settledAt, Speed, drinkUntil)
-- that are not finite numbers of 0 or more, coins that are not whole, rebirths that are not a whole
-- number up to the last rebirth the game has, beasts of a species or a mutation the game does not
-- have, biomes nobody can have bought and a cartBroken that is not a boolean. A rule given such a
-- profile could throw (EconomyRules.beastRate does for an unknown species, Wallet.change at a
-- rebirth for coins that are not whole), so none gets it.
function ProfileRules.validate(profile: Profile): { string }
	local problems = {}
	checkUpgrades(profile.upgrades, problems)
	checkNumbers(profile, problems)
	checkBeasts(profile.beasts, problems)
	checkBiomes(profile.biomes, problems)
	if type(profile.cartBroken) ~= "boolean" then
		table.insert(problems, `cartBroken is {tostring(profile.cartBroken)}, not true or false`)
	end
	return problems
end

-- Brings `data`, a profile as it was saved, to CURRENT_VERSION in the same table and returns it:
-- runs the migrations it is missing, fills the fields it lacks from the template, nested ones
-- included, and validates the result. Throws when the version is newer than this server's, has
-- no migration or is not a version, when a migration throws, when a field holds another type than
-- the template's and when the result does not pass `validate`; `data` is then exactly as it came.
-- `migrations` stands in for the game's own steps, and only tests pass it.
function ProfileRules.migrate(data: any, migrations: Migrations?): Profile
	if type(data) ~= "table" then
		error(`ProfileRules: the saved profile is not a table ({type(data)})`)
	end
	-- Every change goes to a copy first: whoever holds `data` saves it even when this throws, and
	-- a profile converted halfway would be converted again on the next load.
	local draft: Saved = deepCopy(data)
	for _, step in stepsFrom(draft.version, migrations or MIGRATIONS) do
		step(draft)
	end
	draft.version = CURRENT_VERSION
	-- Reason: the template is read field by field, to compare it with what was saved.
	local template: Saved = ProfileRules.template() :: any
	for field, default in template do
		if draft[field] ~= nil and type(draft[field]) ~= type(default) then
			error(`ProfileRules: the field "{field}" is a {type(draft[field])}`)
		end
	end
	fill(draft, template)
	-- Reason: every field now has the template's type; validate checks what is inside them.
	local problems = ProfileRules.validate(draft :: any)
	if #problems > 0 then
		error(`ProfileRules: the profile is invalid: {table.concat(problems, "; ")}`)
	end
	-- Nothing throws from here on. The result goes into `data` itself, the table the store saves.
	table.clear(data)
	for field, value in draft do
		data[field] = value
	end
	return data
end

-- Sets when the profile was created, in seconds since the Unix epoch, unless it already knows.
function ProfileRules.markCreated(profile: Profile, createdAt: number)
	if profile.createdAt == 0 then
		profile.createdAt = createdAt
	end
end

return ProfileRules
