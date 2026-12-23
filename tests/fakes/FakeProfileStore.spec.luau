--!strict
-- Tests for FakeProfileStore: the double behaves like vendor/ProfileStore.luau where Persistence
-- relies on it. Each test names the part of the real store it imitates.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type FakeProfile = FakeProfileStore.FakeProfile

-- A call to StartSessionAsync running in its own thread, as Persistence makes it.
type Call = { done: boolean, result: FakeProfile? }

local KEY = "Player_1"

local store: FakeProfileStore.FakeProfileStore

-- Starts a session of `key` in its own thread and returns the call, which fills in when it ends.
local function start(key: string): Call
	local call: Call = { done = false, result = nil }
	task.spawn(function()
		call.result = store:StartSessionAsync(key)
		call.done = true
	end)
	return call
end

-- Opens the session of `key` and returns its profile.
local function openSession(key: string): FakeProfile
	local call = start(key)
	store:answer()
	return assert(call.result, "expected the session to open")
end

-- Returns the beasts saved in the store under `key`.
local function savedBeasts(key: string): unknown
	return assert(store:saved(key), "expected saved data under the key").beasts
end

-- Records, in order, every OnLastSave reason and every OnSessionEnd of `profile`.
local function recordEnd(profile: FakeProfile): { string }
	local events: { string } = {}
	profile.OnLastSave:Connect(function(reason: string)
		table.insert(events, `last save: {reason}`)
	end)
	profile.OnSessionEnd:Connect(function()
		table.insert(events, "session end")
	end)
	return events
end

-- Records, in order, the beasts of every OnAfterSave of `profile`.
local function recordSaves(profile: FakeProfile): { unknown }
	local saved: { unknown } = {}
	profile.OnAfterSave:Connect(function(data: { [string]: unknown })
		table.insert(saved, data.beasts)
	end)
	return saved
end

beforeEach(function()
	store = FakeProfileStore.new({ beasts = {} })
end)

describe("FakeProfileStore when a session starts", function()
	it("throws for a key whose session is already open in this server", function()
		openSession(KEY)

		expect(function()
			store:StartSessionAsync(KEY)
		end).toThrow("already")
	end)

	it("returns nil to every start once the server is closing", function()
		store:close()

		-- The real store answers at once, without waiting for the DataStore.
		local first, second = start(KEY), start("Player_2")

		expect(first.done).toBe(true)
		expect(first.result).toBeNil()
		expect(second.done).toBe(true)
		expect(second.result).toBeNil()
		expect(store:saved(KEY)).toBeNil()
	end)

	it("failNext(2) makes the next two starts come back nil and the third one load", function()
		store:failNext(2)

		-- One after the other, as Persistence tries: two calls at once would share one answer.
		local calls: { Call } = {}
		for _ = 1, 3 do
			table.insert(calls, start(KEY))
			store:answer()
		end

		expect(calls[1].result).toBeNil()
		expect(calls[2].result).toBeNil()
		expect(calls[3].result).toBe(store:active(KEY))
		expect(calls[3].result).never.toBeNil()
	end)

	it("gives the profile to the later of two starts for one key, nil to the earlier", function()
		-- The real store hands the DataStore answer to the newest call (a quick rejoin).
		local earlier, later = start(KEY), start(KEY)
		store:answer()

		expect(earlier.done).toBe(true)
		expect(earlier.result).toBeNil()
		expect(later.result).toBe(store:active(KEY))
		expect(later.result).never.toBeNil()
	end)
end)

describe("FakeProfileStore when a session ends", function()
	it("EndSession saves, fires OnLastSave with Manual and then OnSessionEnd, once", function()
		local profile = openSession(KEY)
		local events = recordEnd(profile)
		profile.Data.beasts = { "b1" }

		profile:EndSession()
		profile:EndSession()

		expect(events).toEqual({ "last save: Manual", "session end" })
		expect(savedBeasts(KEY)).toEqual({ "b1" })
	end)

	it("stealSession saves, fires OnLastSave with External and then OnSessionEnd, once", function()
		local profile = openSession(KEY)
		local events = recordEnd(profile)
		profile.Data.beasts = { "b1" }

		store:stealSession(KEY)
		profile:EndSession()

		expect(events).toEqual({ "last save: External", "session end" })
		expect(profile:IsActive()).toBe(false)
		expect(savedBeasts(KEY)).toEqual({ "b1" })
	end)

	it("loseSession fires only OnSessionEnd and saves nothing", function()
		-- The real store finds out at a save that another server already owns the profile.
		local profile = openSession(KEY)
		local events = recordEnd(profile)
		profile.Data.beasts = { "b1" }

		store:loseSession(KEY)

		expect(events).toEqual({ "session end" })
		expect(profile:IsActive()).toBe(false)
		expect(savedBeasts(KEY)).toEqual({})
	end)

	it("close fires OnLastSave with Shutdown for every active session", function()
		local first, second = openSession(KEY), openSession("Player_2")
		local firstEvents, secondEvents = recordEnd(first), recordEnd(second)

		store:close()

		expect(firstEvents).toEqual({ "last save: Shutdown", "session end" })
		expect(secondEvents).toEqual({ "last save: Shutdown", "session end" })
		expect(store.IsClosing).toBe(true)
	end)
end)

describe("FakeProfileStore when a profile saves", function()
	it("Save writes and tells OnAfterSave what it wrote, at once by default", function()
		local profile = openSession(KEY)
		local saved = recordSaves(profile)
		profile.Data.beasts = { "b1" }
		expect(profile.LastSavedData.beasts).toEqual({})

		profile:Save()

		expect(saved).toEqual({ { "b1" } })
		expect(profile.LastSavedData.beasts).toEqual({ "b1" })
		expect(savedBeasts(KEY)).toEqual({ "b1" })
	end)

	it("a held save lands later, with the data of when it was asked", function()
		local profile = openSession(KEY)
		local saved = recordSaves(profile)
		store:holdSaves()
		profile.Data.beasts = { "b1" }
		profile:Save()
		profile.Data.beasts = { "b1", "b2" }
		profile:Save()
		expect(saved).toEqual({})

		store:finishSaves(1)
		expect(savedBeasts(KEY)).toEqual({ "b1" })
		expect(profile.saves).toBe(1)
		store:finishSaves()
		profile:Save()

		expect(saved).toEqual({ { "b1" }, { "b1", "b2" }, { "b1", "b2" } })
		expect(profile.saves).toBe(3)
	end)
end)

describe("FakeProfileStore when a save fails", function()
	it("failSaves(1) makes the next save write nothing and tell only onError", function()
		local profile = openSession(KEY)
		local errors = {}
		store.onError = function(_: string, key: string)
			table.insert(errors, key)
		end
		local saved = recordSaves(profile)
		store:failSaves(1)
		profile.Data.beasts = { "b1" }

		profile:Save()
		expect(saved).toEqual({})
		expect(savedBeasts(KEY)).toEqual({})
		expect(errors).toEqual({ KEY })
		profile:Save()

		expect(saved).toEqual({ { "b1" } })
		expect(errors).toEqual({ KEY })
	end)
end)

describe("FakeProfileStore when a session ends with saves on their way", function()
	it("holds the last save too: the session ends first and the data lands later", function()
		local profile = openSession(KEY)
		local events, saved = recordEnd(profile), recordSaves(profile)
		store:holdSaves()
		profile:Save()
		profile.Data.beasts = { "b1" }

		profile:EndSession()
		expect(events).toEqual({ "last save: Manual", "session end" })
		expect(profile:IsActive()).toBe(false)
		expect(saved).toEqual({})
		-- The save asked before goes first, then the last one.
		store:finishSaves()

		expect(saved).toEqual({ {}, { "b1" } })
		expect(savedBeasts(KEY)).toEqual({ "b1" })
	end)

	it("failSaves does not stop the last save", function()
		-- The real store repeats it until it gets through.
		local profile = openSession(KEY)
		store:failSaves(1)
		profile.Data.beasts = { "b1" }

		profile:EndSession()

		expect(savedBeasts(KEY)).toEqual({ "b1" })
	end)

	it("a lost session hears what the store holds, never its own data", function()
		-- The real store fires OnAfterSave with what it read, also when it wrote nothing.
		local profile = openSession(KEY)
		local saved = recordSaves(profile)
		store:holdSaves()
		profile.Data.beasts = { "b1" }
		profile:Save()

		store:loseSession(KEY)
		store:finishSaves()

		expect(saved).toEqual({ {} })
		expect(savedBeasts(KEY)).toEqual({})
	end)
end)
