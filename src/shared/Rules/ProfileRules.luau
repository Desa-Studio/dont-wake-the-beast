--!strict
-- ProfileRules: what a new profile holds and how a saved one is brought to the current version.
local Profile = require(script.Parent.Parent.Types.Profile)

type Profile = Profile.Profile

-- Reason: a profile as some version saved it; only that version's migration knows its fields.
type Saved = { [string]: any }

local CURRENT_VERSION = 1

-- MIGRATIONS[n] turns, in place, a profile of version n into one of version n + 1. A change of
-- the profile adds its step here, raises CURRENT_VERSION, and comes with a test and with a
-- fixture of version n in tests/fixtures.
local MIGRATIONS: { [number]: (saved: Saved) -> () } = {}
table.freeze(MIGRATIONS)

local ProfileRules = {}

ProfileRules.CURRENT_VERSION = CURRENT_VERSION

-- Returns the profile of a player who has never played, in a new table on every call.
-- `createdAt` is 0 until `markCreated` sets it: the template is built once, before any player.
function ProfileRules.template(): Profile
	return { version = CURRENT_VERSION, createdAt = 0, beasts = {} }
end

-- Returns the steps that take a profile from `version` to CURRENT_VERSION, in order. Throws when
-- there is no such path, which is what keeps `migrate` from touching a profile it cannot read.
local function stepsFrom(version: unknown): { (saved: Saved) -> () }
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
		local step = MIGRATIONS[from]
		if not step then
			error(`ProfileRules: no migration from version {from}`)
		end
		table.insert(steps, step)
	end
	return steps
end

-- Brings `data`, a profile as it was saved, to CURRENT_VERSION in the same table and returns it:
-- runs the migrations it is missing and fills the fields it lacks from the template. Throws,
-- before changing anything, when the version is newer than this server's, has no migration or is
-- not a version; and at the end when a field holds another type than the template's.
function ProfileRules.migrate(data: any): Profile
	if type(data) ~= "table" then
		error(`ProfileRules: the saved profile is not a table ({type(data)})`)
	end
	for _, step in stepsFrom(data.version) do
		step(data)
	end
	data.version = CURRENT_VERSION
	-- Reason: the template is read field by field, to compare it with what was saved.
	local template: Saved = ProfileRules.template() :: any
	for field, default in template do
		if data[field] == nil then
			data[field] = default
		elseif type(data[field]) ~= type(default) then
			error(`ProfileRules: the field "{field}" is a {type(data[field])}`)
		end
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
