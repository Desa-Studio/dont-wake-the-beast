--!strict
-- Tests for PlayerSession: one session per player in the server, opened and closed with them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local PlayerSession: Context.PlayerSessionService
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
