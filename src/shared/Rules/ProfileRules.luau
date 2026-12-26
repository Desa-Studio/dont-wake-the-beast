--!strict
-- ProfileRules: what a new profile holds, how a saved one is brought to the current version and
-- what a profile must hold before any service plays with it.
local Trip = require(script.Parent.Parent.Config.Trip)
local Economy = require(script.Parent.Parent.Types.Economy)
local Profile = require(script.Parent.Parent.Types.Profile)
local CollectionRules = require(script.Parent.CollectionRules)
local ProfileChecks = require(script.Parent.ProfileChecks)

type Profile = Profile.Profile

-- Reason: a profile as some version saved it; only that version's migration knows its fields.
type Saved = { [string]: any }

-- The steps between versions, each under the version it starts from.
export type Migrations = { [number]: (saved: Saved) -> () }

local CURRENT_VERSION = 13
-- How many steps the tutorial had until version 13.
local OLD_STEPS = 6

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
-- rebirths, a biome, an Energy Drink or an upgrade: whoever sold every beast and spent every coin
-- still has what they bought.
local function hasPlayed(saved: Saved): boolean
	for _, field in { "beasts", "biomes" } do
		if type(saved[field]) == "table" and next(saved[field]) ~= nil then
			return true
		end
	end
	for _, field in { "rebirths", "speed", "coins", "uncollected", "drinkUntil" } do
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
		tutorialStep = if hasPlayed(saved) then OLD_STEPS else 0,
		purchaseIds = {},
	})
end

-- The beasts of `saved` that can be read. A broken one is not: the checks after the migrations name
-- it, and refuse the profile.
local function readableBeasts(saved: Saved): { Economy.PenEntry }
	local readable = {}
	for _, beast in if type(saved.beasts) == "table" then saved.beasts else {} do
		if type(beast) ~= "table" or type(beast.species) ~= "string" then
			continue
		end
		if beast.mutation == nil or type(beast.mutation) == "string" then
			table.insert(readable, beast)
		end
	end
	return readable
end

-- Version 6 adds the collection, which starts with the beasts already in the pen, its rewards, none
-- collected, and the settings (decision D97). Each field is set only when it is missing and nothing
-- of version 5 is touched, so running it twice changes nothing.
local function toVersion6(saved: Saved)
	addMissing(saved, {
		collection = CollectionRules.fromBeasts(readableBeasts(saved)),
		collectionClaimed = {},
		settings = ProfileChecks.defaultSettings(),
	})
end

-- Version 7 adds how many goals after the tutorial the player collected, none (spec 006). It is set only
-- when it is missing and nothing of version 6 is touched, so running it twice changes nothing.
local function toVersion7(saved: Saved)
	addMissing(saved, { goalsDone = 0 })
end

-- Version 8 adds the species and mutations whose reward waits: none, whatever the collection has; the codes
-- used, the friends invited and the beast that follows the player (spec 007). Each field is set only when it
-- is missing and nothing of version 7 is touched, so running it twice changes nothing.
local function toVersion8(saved: Saved)
	addMissing(saved, {
		collectionDue = {},
		codes = {},
		referrals = 0,
		wasReferred = false,
		companion = "",
	})
end

-- Version 9 adds what the player did of the goals past those `goalsDone` counts: nothing yet, as what they
-- have already is paid the next time they play (spec 009). It is set only when it is missing and nothing of
-- version 8 is touched, so running it twice changes nothing.
local function toVersion9(saved: Saved)
	addMissing(saved, { goalTally = ProfileChecks.newTally() })
end

-- Version 10 adds what the player bought in the last visit of the night peddler, nothing (spec 009, K). It is set
-- only when it is missing and nothing of version 9 is touched, so running it twice changes nothing.
local function toVersion10(saved: Saved)
	addMissing(saved, { peddler = ProfileChecks.noPurchases() })
end

-- Version 11 adds how many beasts woke up bigger in the Dream Bed, none (spec 010, P); when the one in it wakes up
-- is in the beast itself, and no beast of version 10 has it. It is set only when it is missing and nothing of
-- version 10 is touched, so running it twice changes nothing.
local function toVersion11(saved: Saved)
	addMissing(saved, { dreamsDone = 0 })
end

-- Version 12 adds whether the player wears the pajamas of the first rebirth: they do, until they take them off
-- (spec 012, AL). It is set only when it is missing and nothing of version 11 is touched, so running it twice
-- changes nothing. Settings that are not a table are mended after the migrations.
local function toVersion12(saved: Saved)
	if type(saved.settings) == "table" then
		addMissing(saved.settings, { pajamas = true })
	end
end

-- Version 13 has one more step in the tutorial, the fourth: a Dandy Dozer before the treadmill (spec 013). Who was
-- past that place goes on where they were, one number later, and never sees it. A step that the tutorial of version 12
-- did not have is left for the checks after the migrations.
local function toVersion13(saved: Saved)
	local done = saved.tutorialStep
	if type(done) == "number" and done >= 4 and done <= OLD_STEPS then
		saved.tutorialStep = done + 1
	end
end

-- MIGRATIONS[n] turns, in place, a profile of version n into one of version n + 1. A change of
-- the profile adds its step here, raises CURRENT_VERSION, and comes with a test and with a
-- fixture of version n in tests/fixtures.
local MIGRATIONS: Migrations = {
	[1] = toVersion2,
	[2] = toVersion3,
	[3] = toVersion4,
	[4] = toVersion5,
	[5] = toVersion6,
	[6] = toVersion7,
	[7] = toVersion8,
	[8] = toVersion9,
	[9] = toVersion10,
	[10] = toVersion11,
	[11] = toVersion12,
	[12] = toVersion13,
}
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
		dreamsDone = 0,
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
		collection = {},
		collectionClaimed = {},
		settings = ProfileChecks.defaultSettings(),
		goalsDone = 0,
		collectionDue = {},
		codes = {},
		referrals = 0,
		wasReferred = false,
		companion = "",
		goalTally = ProfileChecks.newTally(),
		peddler = ProfileChecks.noPurchases(),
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

-- Returns one line per problem of `profile`, empty when it has none: upgrade levels that are not
-- whole numbers in their range, amounts (coins, uncollected coins, settledAt, Speed, drinkUntil)
-- that are not finite numbers of 0 or more, coins that are not whole, rebirths that are not a whole
-- number up to the last rebirth the game has, beasts of a species or a mutation the game does not
-- have, biomes nobody can have bought, a cartBroken that is not a boolean and shop fields that no
-- purchase leaves (ProfileChecks.checkShop). A rule given such a profile could throw
-- (EconomyRules.beastRate does for an unknown species, Wallet.change at a rebirth for coins that
-- are not whole), so none gets it. It says nothing of the collection, its rewards, the settings, the
-- goals, the peddler, the dreams or the size and the hour of a beast: `migrate` mends those first (ProfileChecks.mendFinish).
function ProfileRules.validate(profile: Profile): { string }
	local problems = {}
	ProfileChecks.checkUpgrades(profile.upgrades, problems)
	ProfileChecks.checkNumbers(profile, problems)
	ProfileChecks.checkBeasts(profile.beasts, problems)
	ProfileChecks.checkBiomes(profile.biomes, problems)
	if type(profile.cartBroken) ~= "boolean" then
		table.insert(problems, `cartBroken is {tostring(profile.cartBroken)}, not true or false`)
	end
	ProfileChecks.checkShop(profile, problems)
	return problems
end

-- Brings `data`, a profile as it was saved, to CURRENT_VERSION in the same table and returns it, with
-- the name of each thing that came broken and was mended: runs the migrations it is missing, mends
-- the fields of versions 6 to 12 (ProfileChecks.mendFinish), fills the fields it lacks from the template,
-- nested ones included, and validates the result. Throws when the version is newer than this
-- server's, has no migration or is not a version, when a migration throws, when a field holds
-- another type than the template's and when the result does not pass `validate`; `data` is then
-- exactly as it came.
-- `migrations` stands in for the game's own steps, and only tests pass it.
function ProfileRules.migrate(data: any, migrations: Migrations?): (Profile, { string })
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
	-- Before any check: what it mends never keeps a player out.
	local mended = ProfileChecks.mendFinish(draft)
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
	return data, mended
end

-- Sets when the profile was created, in seconds since the Unix epoch, and gives a new player the Second Chances
-- they start with; nothing to a profile that already knows. They are not in the template: a saved profile takes
-- from it what it lacks.
function ProfileRules.markCreated(profile: Profile, createdAt: number)
	if profile.createdAt ~= 0 then
		return
	end
	profile.createdAt = createdAt
	if Trip.FreeSecondChances > 0 then
		profile.secondChances += Trip.FreeSecondChances
		profile.freeChance = true
	end
end

return ProfileRules
