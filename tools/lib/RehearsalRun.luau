--!strict
-- Runs the trial of the saved profiles (tools/rehearse): two readings of one account, before and after
-- playing. It only reads Roblox. The first reading stays in this computer and is never committed: a profile
-- holds the gift codes its player used, and the repository is public.
local net = require("@lune/net")
local serde = require("@lune/serde")

local LaunchHttp = require("./LaunchHttp")
local LaunchIo = require("./LaunchIo")
local LaunchRecord = require("./LaunchRecord")
local Rehearsal = require("./Rehearsal")
local RehearsalGuard = require("./RehearsalGuard")

export type World = LaunchRecord.Disk & {
	universeId: string,
	userId: string,
	rules: Rehearsal.Rules,
	send: (LaunchHttp.Request) -> LaunchHttp.Response,
	say: (line: string) -> (),
	-- Where the first reading is kept.
	keptAt: string,
	-- The time in UTC, as Roblox writes it: 2026-12-25T10:30:00Z.
	now: () -> string,
}

local RehearsalRun = {}

local STORE = "PlayerProfiles"

local function get(world: World, url: string, needs: string): LaunchIo.Json
	local response = world.send(LaunchHttp.get(url, needs))
	if not response.ok then
		local hint = if response.statusCode == 404
			then `the account {world.userId} has no profile in this game`
			else `the key needs {needs}`
		error(
			`HTTP {response.statusCode}: {hint}. Roblox said: {string.sub(response.body, 1, 300)}`,
			0
		)
	end
	local answer = LaunchIo.decode(response.body)
	if answer == nil then
		error("Roblox did not answer with JSON: run it again later", 0)
	end
	return answer
end

local function readingOf(world: World): Rehearsal.Reading
	local path = `cloud/v2/universes/{world.universeId}/data-stores/{STORE}/entries`
	local url = `{LaunchHttp.API}/{path}/Player_{world.userId}`
	local entry = get(world, url, "universe-datastores.objects:read")
	local value = entry.value
	if type(value) ~= "table" then
		error("Roblox answered without the profile: run it again later", 0)
	end
	local revisions: { string } = {}
	local page = ""
	repeat
		local list = `{url}:listRevisions?maxPageSize=100{page}`
		local answer = get(world, list, "universe-datastores.versions:list")
		for _, one in LaunchIo.list(answer, "dataStoreEntries") do
			table.insert(revisions, tostring(one.revisionId))
		end
		local token = answer.nextPageToken
		page = if type(token) == "string" and token ~= ""
			then `&pageToken={net.urlEncode(token)}`
			else ""
	until page == ""
	return {
		value = value,
		revision = tostring(entry.revisionId),
		writtenAt = tostring(entry.revisionCreateTime),
		revisions = revisions,
	}
end

local function remember(world: World, state: "read" | "passed")
	local record = LaunchRecord.read(world)
	record.rehearsals[world.universeId] =
		RehearsalGuard.mark(world.rules.CURRENT_VERSION, state, string.sub(world.now(), 1, 10))
	LaunchRecord.save(world, record)
end

-- Reads the profile that nobody has opened yet with this version, and keeps it. Returns why it cannot be.
function RehearsalRun.before(world: World): { string }
	local reading = readingOf(world)
	local problems = Rehearsal.unready(reading, world.rules, world.now())
	if #problems > 0 then
		return problems
	end
	local kept = { userId = world.userId, reading = reading }
	world.write(world.keptAt, serde.encode("json", kept, true) .. "\n")
	remember(world, "read")
	local data = reading.value.Data
	world.say(
		`read: version {data.version}, {#data.beasts} beasts, {data.coins or 0} coins, {#reading.revisions} copies`
	)
	return {}
end

-- Reads it again and compares. Returns what was lost.
function RehearsalRun.after(world: World): { string }
	if not world.exists(world.keptAt) then
		return {
			`{world.keptAt} is not here: the first reading was not done in this computer`,
		}
	end
	local kept = LaunchIo.decode(world.read(world.keptAt))
	if kept == nil or kept.userId ~= world.userId or type(kept.reading) ~= "table" then
		return { `{world.keptAt} is not the first reading of the account {world.userId}` }
	end
	-- Reason: written by `before`, and its shape was checked above.
	local first = kept.reading :: any
	local problems = Rehearsal.compare(first, readingOf(world), world.rules, world.userId)
	if #problems == 0 then
		remember(world, "passed")
	end
	return problems
end

return RehearsalRun
