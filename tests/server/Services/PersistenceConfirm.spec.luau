--!strict
-- Tests for Persistence.saveConfirmed (decision D86): the answer is true only when the store said it
-- saved data that the caller accepts, whatever happens to the player or to the saves meanwhile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
local profileV1 = require(ReplicatedStorage.Tests.fixtures.ProfileV1)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type FakeProfile = FakeProfileStore.FakeProfile

-- A call to saveConfirmed running in its own thread, as the handler of a receipt makes it.
type Call = { done: boolean, result: boolean? }

local USER_ID = 501
local KEY = `Player_{USER_ID}`

local Persistence: Context.PersistenceService
local PlayerSession: Context.PlayerSessionService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local players: FakePlayers.FakePlayers
local store: FakeProfileStore.FakeProfileStore
local clock: FakeClock.FakeClock

-- Joins the player and returns them with their session and the profile the store has open.
local function enter(): (Player, Session, FakeProfile)
	local player = players:join(USER_ID)
	store:answer()
	local session = assert(PlayerSession.get(player), "expected a session")
	assert(session.state == "ready", "expected the session to be ready")
	return player, session, assert(store:active(KEY), "expected an open profile")
end

-- Writes `purchaseId` in the profile of `session`, as a receipt does.
local function grant(session: Session, purchaseId: string)
	table.insert(assert(session.profile, "expected the profile").purchaseIds, purchaseId)
end

-- Accepts saved data that holds `purchaseId`.
-- Reason: saved data, of any shape.
local function holds(purchaseId: string): (saved: any) -> boolean
	return function(saved: any): boolean
		return table.find(saved.purchaseIds, purchaseId) ~= nil
	end
end

-- Asks for a confirmed save with `purchaseId` in it. The call fills in when it answers.
local function confirm(session: Session, purchaseId: string): Call
	local call: Call = { done = false, result = nil }
	task.spawn(function()
		call.result = Persistence.saveConfirmed(session, holds(purchaseId))
		call.done = true
	end)
	return call
end

-- Lets `seconds` pass on the server clock and gives the waits a frame to see it.
local function pass(seconds: number)
	clock:advance(seconds)
	task.wait()
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	Persistence = require(ServerScriptService.Server.Services.Persistence)
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	players = FakePlayers.new()
	store = FakeProfileStore.new(ProfileRules.template())
	clock = FakeClock.new(1000)
	Lifecycle.run({ PlayerSession, Persistence }, {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		profileStore = store:asStore(),
		frame = Signal.new(),
	})
end)

describe("Persistence.saveConfirmed", function()
	it("answers true once the store saved the data", function()
		local _, session, profile = enter()
		store:holdSaves()
		grant(session, "new")

		local call = confirm(session, "new")
		pass(1)
		expect(call.done).toBe(false)
		store:finishSaves()
		pass(0)

		expect(call.result).toBe(true)
		expect(profile.saves).toBe(1)
		-- Nothing of the wait stays on the profile, which lives as long as the player.
		expect(#profile.OnAfterSave:GetConnections()).toBe(0)
	end)

	it("does not take an older save for the new one", function()
		local _, session = enter()
		store:holdSaves()
		Persistence.saveNow(session)
		grant(session, "new")

		local call = confirm(session, "new")
		store:finishSaves(1)
		pass(1)
		expect(call.done).toBe(false)
		store:finishSaves(1)
		pass(0)

		expect(call.result).toBe(true)
	end)
end)

describe("Persistence.saveConfirmed asked twice at once", function()
	it("answers each of two waits at once by its own data", function()
		local _, session = enter()
		store:holdSaves()
		grant(session, "first")
		local first = confirm(session, "first")
		grant(session, "second")
		local second = confirm(session, "second")

		store:finishSaves(1)
		pass(0)
		expect(first.result).toBe(true)
		expect(second.done).toBe(false)
		store:finishSaves(1)
		pass(0)

		expect(second.result).toBe(true)
	end)
end)

describe("Persistence.saveConfirmed when saves fail", function()
	it("saves again when a save fails", function()
		local _, session, profile = enter()
		store:failSaves(1)
		grant(session, "new")

		local call = confirm(session, "new")
		pass(14)
		expect(call.done).toBe(false)
		expect(profile.saves).toBe(0)
		pass(1)

		expect(call.result).toBe(true)
		expect(profile.saves).toBe(1)
	end)

	it("answers false after three saves that fail", function()
		local _, session, profile = enter()
		store:failSaves(3)
		grant(session, "new")

		local call = confirm(session, "new")
		pass(15)
		pass(15)
		pass(14)
		expect(call.done).toBe(false)
		pass(1)

		expect(call.done).toBe(true)
		expect(call.result).toBe(false)
		expect(profile.saves).toBe(0)
		expect(#profile.OnAfterSave:GetConnections()).toBe(0)
	end)
end)

describe("Persistence.saveConfirmed when a save throws", function()
	it("goes on after a save that throws", function()
		local _, session, profile = enter()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local save = profile.Save
		profile.Save = function(): ()
			error("the store failed")
		end
		grant(session, "new")

		local call = confirm(session, "new")
		expect(call.done).toBe(false)
		profile.Save = save
		pass(15)

		expect(call.result).toBe(true)
		expect(warn).toHaveBeenCalledWith(
			"Persistence",
			expect.stringContaining("the store failed")
		)
	end)
end)

describe("Persistence.saveConfirmed with data saved before", function()
	it("answers true for data the store already had, though the new save fails", function()
		local _, session = enter()
		grant(session, "old")
		Persistence.saveNow(session)
		store:failSaves(3)

		expect(confirm(session, "old").result).toBe(true)
	end)

	it("reads as not saved the data that the check cannot read", function()
		-- What the store holds until the first save is a version 1 profile, without receipts.
		store:seed(KEY, profileV1())
		local _, session = enter()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		store:holdSaves()
		grant(session, "new")

		local call = confirm(session, "new")
		expect(call.done).toBe(false)
		expect(warn).toHaveBeenCalled()
		store:finishSaves()
		pass(0)

		expect(call.result).toBe(true)
	end)
end)

describe("Persistence.saveConfirmed when the session ends", function()
	-- Expects a wait to outlive the session that `leave` ends, until its last save lands. Only that
	-- save carries the data: the one of the wait fails.
	local function expectLastSaveCounts(leave: (player: Player) -> ())
		local player, session, profile = enter()
		store:failSaves(1)
		store:holdSaves()
		grant(session, "new")

		local call = confirm(session, "new")
		leave(player)
		pass(0)
		expect(profile:IsActive()).toBe(false)
		expect(call.done).toBe(false)
		store:finishSaves()
		pass(0)

		expect(call.result).toBe(true)
		expect(holds("new")(store:saved(KEY))).toBe(true)
	end

	it("counts the last save of a player who leaves", function()
		expectLastSaveCounts(function(player: Player)
			players:leave(player)
		end)
	end)

	it("counts the last save when another server asks for the profile", function()
		expectLastSaveCounts(function()
			store:stealSession(KEY)
		end)
	end)
end)

describe("Persistence.saveConfirmed without a profile to save", function()
	it("answers false when another server took the profile", function()
		local _, session, profile = enter()
		store:holdSaves()
		grant(session, "new")

		local call = confirm(session, "new")
		store:loseSession(KEY)
		store:finishSaves()
		for _ = 1, 3 do
			pass(15)
		end

		expect(call.done).toBe(true)
		expect(call.result).toBe(false)
		expect(profile.saves).toBe(0)
		expect(holds("new")(store:saved(KEY))).toBe(false)
	end)

	it("answers false for a session without a profile", function()
		local loading = assert(PlayerSession.get(players:join(USER_ID)), "expected a session")
		local whileLoading = confirm(loading, "new")
		store:answer()
		players:leave(loading.player)
		local afterLeaving = confirm(loading, "new")

		-- Both at once, without waiting.
		expect(whileLoading.done and afterLeaving.done).toBe(true)
		expect(whileLoading.result).toBe(false)
		expect(afterLeaving.result).toBe(false)
	end)
end)
