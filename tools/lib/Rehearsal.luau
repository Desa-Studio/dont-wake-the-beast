--!strict
-- The trial of the saved profiles: reads the profile of an account before a new version of the game and
-- after playing with it, and names what was lost. The rules of the game say how the old profile has to
-- look today. No network and no files here.

-- Reason: a profile as any version saved it.
type Data = { [string]: any }

-- An entry of the data store and the ids of its copies, the newest first.
export type Reading = { value: Data, revisions: { string } }

-- What it uses of Rules/ProfileRules.
export type Rules = {
	CURRENT_VERSION: number,
	migrate: (data: any) -> (any, { string }),
}

local Rehearsal = {}

-- Amounts that only go up while nobody buys or sells.
local GROWING = {
	"coins",
	"speed",
	"rebirths",
	"speedStep",
	"secondChances",
	"tutorialStep",
	"goalsDone",
	"dreamsDone",
	"referrals",
}
-- Records that keep whatever they had: nothing of them is lost by playing.
local KEPT = { "collection", "collectionClaimed" }
-- Lists where new things go at the end.
local LISTS = { "biomes", "purchaseIds", "codes" }

-- Returns a copy that shares no table with `data`.
function Rehearsal.copy(data: Data): Data
	local copy: Data = {}
	for key, value in data do
		copy[key] = if type(value) == "table" then Rehearsal.copy(value) else value
	end
	return copy
end

local function isOpen(reading: Reading): boolean
	local meta = reading.value.MetaData
	return type(meta) == "table" and meta.ActiveSession ~= nil
end

local function sessionsOf(reading: Reading): number
	local meta = reading.value.MetaData
	return if type(meta) == "table" then tonumber(meta.SessionLoadCount) or 0 else 0
end

-- Returns why the trial cannot start with this profile, one text per reason.
function Rehearsal.unready(reading: Reading, rules: Rules): { string }
	local problems: { string } = {}
	local data = reading.value.Data
	if type(data) ~= "table" then
		return { "the entry has no profile inside" }
	end
	if data.version == rules.CURRENT_VERSION then
		table.insert(
			problems,
			`the profile is already of version {data.version}: somebody played with this version. Use another account`
		)
	end
	local ok, reason = pcall(rules.migrate, Rehearsal.copy(data))
	if not ok then
		table.insert(problems, `the game would not open this profile: {reason}`)
	end
	if isOpen(reading) then
		table.insert(
			problems,
			"somebody is playing with the account: leave the game and wait a minute"
		)
	end
	if #reading.revisions == 0 then
		table.insert(problems, "Roblox lists no copies of the profile: there would be no way back")
	end
	return problems
end

-- Names every key of `before` that `after` does not hold with the same value, at any depth.
local function compareKept(before: Data, after: any, path: string, problems: { string })
	for key, value in before do
		local now = if type(after) == "table" then after[key] else nil
		local name = `{path}.{key}`
		if type(value) == "table" then
			compareKept(value, now, name, problems)
		elseif now ~= value then
			table.insert(problems, `{name} was {value} and is {now}`)
		end
	end
end

local function compareBeasts(before: { Data }, after: any, problems: { string })
	local now: { Data } = if type(after) == "table" then after else {}
	for index, beast in before do
		local one: Data = now[index] or {}
		if one.species ~= beast.species or one.mutation ~= beast.mutation then
			table.insert(
				problems,
				`beast {index} was {beast.species} ({beast.mutation or "Normal"}) and is {one.species} ({one.mutation or "Normal"})`
			)
		end
	end
	if #now <= #before then
		table.insert(problems, `there is no new beast in the pen: it had {#before} and has {#now}`)
	end
end

local function compareLists(before: Data, after: Data, problems: { string })
	for _, field in LISTS do
		local now: { unknown } = if type(after[field]) == "table" then after[field] else {}
		for index, value in before[field] do
			if now[index] ~= value then
				table.insert(problems, `{field} lost its number {index}`)
			end
		end
	end
end

local function compareAmounts(before: Data, after: Data, problems: { string })
	for _, field in GROWING do
		local was, now = before[field], after[field]
		if type(now) ~= "number" or now < was then
			table.insert(problems, `{field} was {was} and is {now}`)
		end
	end
	-- Reason: saved data, narrowed to a table on this line.
	local upgrades: Data = if type(after.upgrades) == "table" then after.upgrades :: any else {}
	for name, level in before.upgrades do
		local now = upgrades[name]
		if type(now) ~= "number" or now < level then
			table.insert(problems, `upgrades.{name} was {level} and is {now}`)
		end
	end
end

-- Compares the data, where `expected` is the old profile as the game of today understands it.
local function compareData(expected: Data, after: Data, problems: { string })
	for _, field in { "version", "createdAt", "wasReferred", "companion" } do
		if after[field] ~= expected[field] then
			table.insert(problems, `{field} should be {expected[field]} and is {after[field]}`)
		end
	end
	for field, value in expected do
		if type(after[field]) ~= type(value) then
			table.insert(problems, `{field} should be a {type(value)} and is {after[field]}`)
		end
	end
	compareBeasts(expected.beasts, after.beasts, problems)
	compareAmounts(expected, after, problems)
	compareLists(expected, after, problems)
	for _, field in KEPT do
		compareKept(expected[field], after[field], field, problems)
	end
	local settings = Rehearsal.copy(expected.settings)
	settings.music = nil
	compareKept(settings, after.settings, "settings", problems)
	if type(after.settings) ~= "table" or after.settings.music ~= false then
		table.insert(problems, "the music is on: turning it off was not kept")
	end
end

local function compareCopies(before: Reading, after: Reading, problems: { string })
	local listed: { [string]: boolean } = {}
	for _, id in after.revisions do
		listed[id] = true
	end
	for _, id in before.revisions do
		if not listed[id] then
			table.insert(problems, `one of the copies of before is gone: {id}`)
		end
		listed[id] = nil
	end
	if next(listed) == nil then
		table.insert(problems, "there is no new copy: nothing was saved since the first reading")
	end
end

-- Returns what is wrong in the profile after the trial, one text per thing. `userId` is the account.
function Rehearsal.compare(
	before: Reading,
	after: Reading,
	rules: Rules,
	userId: string
): { string }
	local problems: { string } = {}
	local data = after.value.Data
	if type(data) ~= "table" then
		return { "the entry has no profile inside" }
	end
	if isOpen(after) then
		table.insert(
			problems,
			"somebody is playing with the account: leave the game and wait a minute"
		)
	end
	local sessions = sessionsOf(after) - sessionsOf(before)
	if sessions < 2 then
		table.insert(problems, `the account has to enter twice and entered {sessions} times`)
	end
	local users = after.value.UserIds
	if type(users) ~= "table" or not table.find(users, tonumber(userId)) then
		table.insert(problems, "the profile does not say whose it is")
	end
	local expected = rules.migrate(Rehearsal.copy(before.value.Data))
	compareData(expected, data, problems)
	compareCopies(before, after, problems)
	return problems
end

return Rehearsal
