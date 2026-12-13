--!strict
-- ProfileRules: what a new profile holds and how a saved one is brought to the current version.
local Economy = require(script.Parent.Parent.Types.Economy)
local Profile = require(script.Parent.Parent.Types.Profile)

type Profile = Profile.Profile

-- Reason: a profile as some version saved it; only that version's migration knows its fields.
type Saved = { [string]: any }

-- The steps between versions, each under the version it starts from.
export type Migrations = { [number]: (saved: Saved) -> () }

local CURRENT_VERSION = 2

-- Returns every upgrade at level 0, in a new table on every call.
local function noUpgrades(): Economy.UpgradeLevels
	return { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
end

-- Version 2 adds the coins, the coins left on the pen and the upgrades (decision D64). Each field
-- is set only when it is missing, and the beasts are never touched, so running it twice changes
-- nothing.
local function toVersion2(saved: Saved)
	local added: Saved = { coins = 0, uncollected = 0, settledAt = 0, upgrades = noUpgrades() }
	for field, value in added do
		if saved[field] == nil then
			saved[field] = value
		end
	end
end

-- MIGRATIONS[n] turns, in place, a profile of version n into one of version n + 1. A change of
-- the profile adds its step here, raises CURRENT_VERSION, and comes with a test and with a
-- fixture of version n in tests/fixtures.
local MIGRATIONS: Migrations = { [1] = toVersion2 }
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

-- Brings `data`, a profile as it was saved, to CURRENT_VERSION in the same table and returns it:
-- runs the migrations it is missing and fills the fields it lacks from the template. Throws when
-- the version is newer than this server's, has no migration or is not a version, when a migration
-- throws and when a field holds another type than the template's; `data` is then exactly as it
-- came. `migrations` stands in for the game's own steps, and only tests pass it.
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
		if draft[field] == nil then
			draft[field] = default
		elseif type(draft[field]) ~= type(default) then
			error(`ProfileRules: the field "{field}" is a {type(draft[field])}`)
		end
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
