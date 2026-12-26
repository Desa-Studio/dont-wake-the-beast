--!strict
-- Tests for PlayerSession: one session per player in the server, opened and closed with them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local PROFILE: Profile.Profile = {
	version = 13,
	createdAt = 0,
	beasts = {},
	dreamsDone = 0,
	coins = 0,
	uncollected = 0,
	settledAt = 0,
	upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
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
	settings = { sound = true, music = true, effects = "Auto", pajamas = true },
	goalsDone = 0,
	collectionDue = {},
	codes = {},
	referrals = 0,
	wasReferred = false,
	companion = "",
	goalTally = { big = {}, giant = false, errands = 0, count = 0 },
	peddler = { visit = 0, shelves = {} },
}

local PlayerSession: Context.PlayerSessionService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local players: FakePlayers.FakePlayers

-- Boots the service against the fake server, the way Main does against the real one.
local function boot()
	Lifecycle.run({ PlayerSession }, { players = players:asService() })
end

-- Returns the session of `player` and fails the test when there is none.
local function sessionOf(player: Player): Session
	local session = PlayerSession.get(player)
	assert(session, "expected an open session for the player")
	return session
end

-- Collects every session a signal fires with.
local function record(signal: Packages.Signal<Session>): { Session }
	local seen: { Session } = {}
	signal:Connect(function(session: Session)
		table.insert(seen, session)
	end)
	return seen
end

beforeEach(function()
	-- The service keeps its state in the module, so every test loads a fresh copy.
	jest.resetModules()
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	players = FakePlayers.new()
end)

describe("PlayerSession when a player joins", function()
	it("creates a session for a player already in the server when it starts", function()
		local player = players:join(101)

		boot()

		local session = PlayerSession.get(player)
		expect(session).toEqual(expect.objectContaining({ player = player, userId = 101 }))
		expect(PlayerSession.all()).toEqual({ session })
	end)

	it("creates a session when a player joins and fires SessionAdded", function()
		boot()
		local added = record(PlayerSession.SessionAdded)

		local player = players:join(202)

		local session = PlayerSession.get(player)
		expect(session).never.toBeNil()
		expect(added).toEqual({ session })
	end)

	it("opens a session in the loading state, without a profile", function()
		boot()

		local session = sessionOf(players:join(303))

		expect(session.state).toBe("loading")
		expect(session.profile).toBeNil()
	end)

	it("keeps one session when PlayerAdded arrives for a player it already has", function()
		local player = players:join(606)
		boot()
		local added = record(PlayerSession.SessionAdded)
		local session = PlayerSession.get(player)

		-- With deferred signals the event of a join can land after start already found the player.
		players.PlayerAdded:Fire(player)

		expect(PlayerSession.get(player)).toBe(session)
		expect(#PlayerSession.all()).toBe(1)
		expect(added).toEqual({})
	end)
end)

describe("PlayerSession.observe", function()
	it(
		"reports the session of a player who was already there and of one who joins later",
		function()
			local early = players:join(701)
			boot()
			local seen: { Session } = {}

			-- Registered after `start` opened the first session, the way a peer's `start` does.
			PlayerSession.observe(function(session: Session)
				table.insert(seen, session)
			end)
			local late = players:join(702)

			expect(seen).toEqual({ sessionOf(early), sessionOf(late) })
		end
	)

	it("stops reporting once its connection is disconnected", function()
		boot()
		local seen: { Session } = {}
		local connection = PlayerSession.observe(function(session: Session)
			table.insert(seen, session)
		end)

		connection:Disconnect()
		players:join(703)

		expect(seen).toEqual({})
	end)
end)

describe("PlayerSession.markReady", function()
	it("sets the profile, moves the session to ready and fires SessionReady once", function()
		boot()
		local session = sessionOf(players:join(801))
		local ready = record(PlayerSession.SessionReady)

		local marked = PlayerSession.markReady(session, PROFILE)

		expect(marked).toBe(true)
		expect(session.profile).toBe(PROFILE)
		expect(session.state).toBe("ready")
		expect(ready).toEqual({ session })
	end)

	it("refuses a session that is already ready, without firing again", function()
		boot()
		local session = sessionOf(players:join(802))
		PlayerSession.markReady(session, PROFILE)
		local ready = record(PlayerSession.SessionReady)

		expect(PlayerSession.markReady(session, PROFILE)).toBe(false)
		expect(ready).toEqual({})
	end)
end)

describe("PlayerSession.markEnded", function()
	it("markEnded moves a ready session to closing and leaves the others", function()
		boot()
		local ready = sessionOf(players:join(811))
		PlayerSession.markReady(ready, PROFILE)
		local loading = sessionOf(players:join(812))
		local closing = record(PlayerSession.SessionClosing)

		PlayerSession.markEnded(ready)
		PlayerSession.markEnded(loading)

		expect(ready.state).toBe("closing")
		-- Still the player's session, profile and all, until the player is gone.
		expect(PlayerSession.get(ready.player)).toBe(ready)
		expect(ready.profile).toBe(PROFILE)
		expect(closing).toEqual({})
		expect(loading.state).toBe("loading")
		-- The player still leaves as any other: SessionClosing fires then, once.
		players:leave(ready.player)
		expect(closing).toEqual({ ready })
	end)
end)

describe("PlayerSession.markReady after the player left", function()
	it("refuses the session of a player who already left, and changes nothing", function()
		boot()
		local player = players:join(803)
		local session = sessionOf(player)
		local ready = record(PlayerSession.SessionReady)
		players:leave(player)

		-- A profile load that ends after the player is gone.
		local marked = PlayerSession.markReady(session, PROFILE)

		expect(marked).toBe(false)
		expect(ready).toEqual({})
		expect(session.state).toBe("closing")
		expect(session.profile).toBeNil()
	end)

	it("refuses the old session of a player who came back", function()
		boot()
		local player = players:join(804)
		local old = sessionOf(player)
		players:leave(player)
		players.PlayerAdded:Fire(player)
		local ready = record(PlayerSession.SessionReady)

		expect(PlayerSession.markReady(old, PROFILE)).toBe(false)
		expect(ready).toEqual({})
		expect(sessionOf(player).state).toBe("loading")
	end)
end)

describe("PlayerSession when a player leaves", function()
	it("destroys the session trove when the player leaves", function()
		boot()
		local player = players:join(404)
		local session = sessionOf(player)
		local cleaned = false
		session.trove:Add(function()
			cleaned = true
		end)

		players:leave(player)

		expect(cleaned).toBe(true)
		expect(PlayerSession.get(player)).toBeNil()
		expect(PlayerSession.all()).toEqual({})
	end)

	it("fires SessionClosing with the session in the closing state, trove still alive", function()
		boot()
		local player = players:join(505)
		local session = sessionOf(player)
		local cleaned = false
		session.trove:Add(function()
			cleaned = true
		end)
		local stateSeen, cleanedSeen
		PlayerSession.SessionClosing:Connect(function(closing: Session)
			stateSeen, cleanedSeen = closing.state, cleaned
		end)

		players:leave(player)

		expect(stateSeen).toBe("closing")
		expect(cleanedSeen).toBe(false)
	end)
end)

describe("PlayerSession when a cleanup throws", function()
	it("counts and warns a cleanup that throws, and the player still leaves", function()
		boot()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local player = players:join(406)
		-- An object whose Destroy throws; SessionCleanup.spec has what happens to the other cleanups.
		-- Reason: Trove's `T & Trackable` parameter rejects a plain table literal under the new solver.
		local breaking: any = {
			Destroy = function()
				error("a cleanup that breaks")
			end,
		}
		sessionOf(player).trove:Add(breaking)

		players:leave(player)

		expect(Log.counter("PlayerSession", "cleanup_failed")).toBe(1)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(PlayerSession.get(player)).toBeNil()
		expect(PlayerSession.all()).toEqual({})
	end)
end)
