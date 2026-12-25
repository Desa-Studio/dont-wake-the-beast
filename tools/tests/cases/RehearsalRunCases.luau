--!strict
-- Cases for lib/RehearsalRun: the two readings of the trial, against a data store in memory.
local serde = require("@lune/serde")

local GameModules = require("../../lib/GameModules")
local Harness = require("../Harness")
local LaunchHttp = require("../../lib/LaunchHttp")
local LaunchRecord = require("../../lib/LaunchRecord")
local ProfileV1 = require("../../../tests/fixtures/ProfileV1")
local Rehearsal = require("../../lib/Rehearsal")
local RehearsalRun = require("../../lib/RehearsalRun")

local expectContains = Harness.expectContains
local expectEqual = Harness.expectEqual
local test = Harness.test

local Rules = GameModules.load("src/shared/Rules/ProfileRules") :: Rehearsal.Rules

type Store = { value: any, revisions: { string }, methods: { string }, files: { [string]: string } }

local function newStore(): (Store, RehearsalRun.World)
	local store: Store = {
		value = { Data = ProfileV1(), MetaData = { SessionLoadCount = 3 }, UserIds = { 148 } },
		revisions = { "c", "b", "a" },
		methods = {},
		files = {},
	}
	local function send(request: LaunchHttp.Request): LaunchHttp.Response
		table.insert(store.methods, request.method)
		local body: { [string]: any } = { value = store.value }
		if string.find(request.url, ":listRevisions", 1, true) then
			-- Two copies a page.
			local first = tonumber(string.match(request.url, "pageToken=(%d+)")) or 1
			local list = {}
			for index = first, math.min(first + 1, #store.revisions) do
				local one: { [string]: any } = { revisionId = store.revisions[index] }
				table.insert(list, one)
			end
			body = { dataStoreEntries = list }
			if first + 2 <= #store.revisions then
				body.nextPageToken = tostring(first + 2)
			end
		end
		return { ok = true, statusCode = 200, body = serde.encode("json", body) }
	end
	local world: RehearsalRun.World = {
		universeId = "111",
		userId = "148",
		rules = Rules,
		send = send,
		say = function() end,
		today = function()
			return "2026-12-25"
		end,
		read = function(path)
			return store.files[path]
		end,
		exists = function(path)
			return store.files[path] ~= nil
		end,
		write = function(path, text)
			store.files[path] = text
		end,
	}
	return store, world
end

-- Somebody plays with the new version as the trial asks.
local function play(store: Store)
	local data = Rules.migrate(store.value.Data) :: any
	table.insert(data.beasts, { species = "meadow_uncommon" })
	data.settings.music = false
	store.value.MetaData.SessionLoadCount += 2
	table.insert(store.revisions, 1, "d")
end

test("a whole trial only reads, and leaves its mark", function()
	local store, world = newStore()
	expectEqual(#RehearsalRun.before(world), 0, "before")
	expectEqual(
		LaunchRecord.read(world).rehearsals["111"],
		`{Rules.CURRENT_VERSION} read 2026-12-25`,
		"mark"
	)
	play(store)
	expectEqual(table.concat(RehearsalRun.after(world), "\n"), "", "after")
	expectEqual(
		LaunchRecord.read(world).rehearsals["111"],
		`{Rules.CURRENT_VERSION} passed 2026-12-25`,
		"mark"
	)
	for _, method in store.methods do
		expectEqual(method, "GET", "method")
	end
end)

test("the profile never goes to the record, which is public", function()
	local _, world = newStore()
	RehearsalRun.before(world)
	local record = world.read(LaunchRecord.PATH)
	expectEqual(string.find(record, "meadow_common", 1, true), nil, "record")
	expectEqual(string.sub(RehearsalRun.BEFORE, 1, 6), "build/", "the reading stays out of git")
end)

test("reading before again after playing does not take the place of the first reading", function()
	local store, world = newStore()
	RehearsalRun.before(world)
	local first = world.read(RehearsalRun.BEFORE)
	play(store)
	expectContains(table.concat(RehearsalRun.before(world), "\n"), "already of version", "problem")
	expectEqual(world.read(RehearsalRun.BEFORE), first, "the first reading")
end)

test("a trial that loses something does not pass", function()
	local store, world = newStore()
	RehearsalRun.before(world)
	play(store)
	store.value.Data.beasts[1] = nil
	expectEqual(#RehearsalRun.after(world) > 0, true, "problems")
	expectContains(LaunchRecord.read(world).rehearsals["111"], "read", "mark")
end)

test("without the first reading there is nothing to compare", function()
	local _, world = newStore()
	expectContains(table.concat(RehearsalRun.after(world), "\n"), "not here", "problem")
end)

return {}
