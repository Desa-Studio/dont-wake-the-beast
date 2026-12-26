--!strict
-- The trial of the saved profiles: reads the profile of an account before a new version of the game and
-- after playing with it, and names what was lost. The rules of the game say how the old profile has to
-- look today. No network and no files here.

-- Reason: a profile as any version saved it.
type Data = { [string]: any }

-- An entry of the data store: what it holds, the id of that copy, when it was written, in UTC, and the
-- ids of every copy Roblox lists.
export type Reading = {
	value: Data,
	revision: string,
	writtenAt: string,
	revisions: { string },
}

-- What it uses of the rules of the game.
export type Rules = {
	CURRENT_VERSION: number,
	migrate: (data: any) -> (any, { string }),
	penCapacity: (penLevel: number) -> number,
}

local Rehearsal = {}

-- Returns the rules of the game, loaded with `load` from the path of a module.
-- Reason: a module of the game, loaded outside Roblox, may return anything.
function Rehearsal.rulesOf(load: (path: string) -> any): Rules
	local profile = load("src/shared/Rules/ProfileRules")
	return {
		CURRENT_VERSION = profile.CURRENT_VERSION,
		migrate = profile.migrate,
		penCapacity = load("src/shared/Rules/UpgradeRules").penCapacity,
	}
end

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
local KEPT = { "collection", "collectionClaimed", "collectionDue", "peddler" }
-- What no message shows: the gift codes work for anybody and the receipts are of the player.
local PRIVATE = { "codes", "purchaseIds" }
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

-- Names every key of `before` that `after` does not hold with the same value, at any depth.
local function compareKept(before: Data, after: any, path: string, problems: { string })
	for key, value in before do
		local now = if type(after) == "table" then after[key] else nil
		local name = if path == "" then tostring(key) else `{path}.{key}`
		if type(value) == "table" then
			compareKept(value, now, name, problems)
		elseif now ~= value then
			table.insert(problems, `{name} was {value} and is {now}`)
		end
	end
end

-- Names what the game itself changes of `data` when it opens it: a step between versions only adds fields, but
-- that of version 13, where the tutorial has a step more: who was past it is one number later.
local function compareOpening(data: Data, opened: Data, problems: { string })
	local saved = Rehearsal.copy(data)
	saved.version = nil
	local step = saved.tutorialStep
	local moves = data.version < 13 and step ~= nil and step >= 4
	if step ~= nil and opened.tutorialStep ~= (if moves then step + 1 else step) then
		table.insert(problems, `tutorialStep was {step} and is {opened.tutorialStep}`)
	end
	saved.tutorialStep = nil
	for _, field in PRIVATE do
		local hidden: { string } = {}
		compareKept({ [field] = saved[field] }, opened, "", hidden)
		if #hidden > 0 then
			table.insert(problems, `{field} would change; what it holds is not shown`)
		end
		saved[field] = nil
	end
	compareKept(saved, opened, "", problems)
end

-- Why the game refuses a profile. Its reasons quote what they refuse.
local function refusal(reason: unknown): string
	for _, field in PRIVATE do
		if string.find(tostring(reason), field, 1, true) then
			return `the game would not open this profile because of {field}; what it holds is not shown`
		end
	end
	return `the game would not open this profile: {reason}`
end

local function hasDreamer(data: Data): boolean
	for _, beast in data.beasts do
		if beast.wakesAt ~= nil then
			return true
		end
	end
	return false
end

-- Returns why the trial cannot start with this profile, one text per reason. `now` is the time in UTC, as
-- Roblox writes it.
function Rehearsal.unready(reading: Reading, rules: Rules, now: string): { string }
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
	local ok, opened = pcall(rules.migrate, Rehearsal.copy(data))
	if ok then
		compareOpening(data, opened, problems)
		if hasDreamer(data) then
			table.insert(
				problems,
				"a beast sleeps in the Dream Bed and would wake up bigger: take it out"
			)
		end
	else
		table.insert(problems, refusal(opened))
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
	-- "2026-12-25T10": a save within the same hour takes the place of the copy before it.
	if string.sub(reading.writtenAt, 1, 13) == string.sub(now, 1, 13) then
		table.insert(problems, "the profile was saved within this hour: wait for the next one")
	end
	return problems
end

local function describe(beast: Data): string
	return `{beast.species} ({beast.mutation or "Normal"}, {beast.size or "Normal"})`
end

-- `capacity` is how many fit in the pen: into a full one no beast can be brought.
local function compareBeasts(before: { Data }, after: any, capacity: number, problems: { string })
	local now: { Data } = if type(after) == "table" then after else {}
	for index, beast in before do
		local was, is = describe(beast), describe(now[index] or {})
		if was ~= is then
			table.insert(problems, `beast {index} was {was} and is {is}`)
		end
	end
	if #now <= #before and #before < capacity then
		table.insert(problems, `there is no new beast in the pen: it had {#before} and has {#now}`)
	end
end

local function compareGoals(before: Data, after: any, problems: { string })
	local now: Data = if type(after) == "table" then after else {}
	compareKept(before.big, now.big, "goalTally.big", problems)
	if before.giant and not now.giant then
		table.insert(problems, "goalTally.giant is lost")
	end
	if type(now.errands) ~= "number" or now.errands < before.errands then
		table.insert(problems, `goalTally.errands was {before.errands} and is {now.errands}`)
	elseif now.errands == before.errands and (tonumber(now.count) or -1) < before.count then
		table.insert(problems, `goalTally.count was {before.count} and is {now.count}`)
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
	local owned = (tonumber(after.coins) or 0) + (tonumber(after.uncollected) or 0)
	if owned < before.coins + before.uncollected then
		table.insert(
			problems,
			`the balance and the coins on the pen were {before.coins + before.uncollected} and are {owned}`
		)
	end
	for name, level in before.upgrades do
		local now = upgrades[name]
		if type(now) ~= "number" or now < level then
			table.insert(problems, `upgrades.{name} was {level} and is {now}`)
		end
	end
end

-- Compares the data, where `expected` is the old profile as the game of today understands it.
local function compareData(expected: Data, after: Data, capacity: number, problems: { string })
	for _, field in { "version", "createdAt", "wasReferred", "companion", "drinkUntil" } do
		if after[field] ~= expected[field] then
			table.insert(problems, `{field} should be {expected[field]} and is {after[field]}`)
		end
	end
	for field, value in expected do
		if type(after[field]) ~= type(value) then
			table.insert(
				problems,
				`{field} should be a {type(value)} and is a {type(after[field])}`
			)
		end
	end
	compareBeasts(expected.beasts, after.beasts, capacity, problems)
	compareGoals(expected.goalTally, after.goalTally, problems)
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

-- The copy the first reading saw is the way back; the older ones expire by themselves.
local function compareCopies(before: Reading, after: Reading, problems: { string })
	if not table.find(after.revisions, before.revision) then
		table.insert(problems, `Roblox does not list the copy of before: {before.revision}`)
	end
	for _, id in after.revisions do
		if not table.find(before.revisions, id) then
			return
		end
	end
	table.insert(problems, "there is no new copy: nothing was saved since the first reading")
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
	local ok, expected = pcall(rules.migrate, Rehearsal.copy(before.value.Data))
	if not ok then
		table.insert(problems, refusal(expected))
		return problems
	end
	compareOpening(before.value.Data, expected, problems)
	compareData(expected, data, rules.penCapacity(expected.upgrades.Pen), problems)
	compareCopies(before, after, problems)
	return problems
end

return Rehearsal
