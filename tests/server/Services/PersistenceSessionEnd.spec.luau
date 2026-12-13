--!strict
-- Tests for Persistence: how the profile session of a player ends, and saving on demand.
-- How a profile is loaded is in Persistence.spec.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local LOAD_FAILED = "We couldn't load your data. Your progress is safe. Please rejoin."
local BEAST: { species: string, mutation: string? } = { species = "meadow_common" }

local Persistence: Context.PersistenceService
local PlayerSession: Context.PlayerSessionService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local players: FakePlayers.FakePlayers
local store: FakeProfileStore.FakeProfileStore
local clock: FakeClock.FakeClock

-- Returns the session of `player` and fails the test when there is none.
local function sessionOf(player: Player): Session
	local session = PlayerSession.get(player)
	assert(session, "expected an open session for the player")
	return session
end

-- Joins a player, lets the store answer and returns the session, ready to play.
local function joinReady(userId: number): Session
	local session = sessionOf(players:join(userId))
	store:answer()
	assert(session.state == "ready", "expected the session to be ready after the load")
	return session
end

-- Returns the profile of a ready session, the table a service changes while the player plays.
local function profileOf(session: Session): Profile.Profile
	return assert(session.profile, "expected the session to have its profile")
end

-- Returns the profile whose session the store has open for `userId`.
local function openProfile(userId: number): FakeProfileStore.FakeProfile
	return assert(store:active(`Player_{userId}`), "expected an open profile session in the store")
end

-- Returns the beasts saved in the store for `userId`.
local function savedBeasts(userId: number): unknown
	return assert(store:saved(`Player_{userId}`), "expected saved data for the player").beasts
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

describe("Persistence when a profile session ends", function()
	it("kicks with the moved message when another server takes the session", function()
		local session = joinReady(401)

		store:stealSession("Player_401")

		-- What the player did since the last save stays on this server: "safe" would not be true.
		expect(players:kickMessage(session.player)).toBe(Config.SessionMovedMessage)
		expect(players:kickMessage(session.player)).never.toBe(LOAD_FAILED)
		expect(Persistence.saveNow(session)).toBe(false)
	end)

	it("kicks with the moved message when the store ends the session without a reason", function()
		-- The real store does not always say why: it may find out at a save that it lost the profile.
		local session = joinReady(404)

		store:loseSession("Player_404")

		expect(players:kickMessage(session.player)).toBe(Config.SessionMovedMessage)
	end)

	it("kicks with the closing message when this server closes", function()
		local session = joinReady(405)

		store:close()

		expect(players:kickMessage(session.player)).toBe(Config.ServerClosingMessage)
	end)
end)

describe("Persistence when the player leaves right as the session gets ready", function()
	it("ends the profile session of a player who leaves inside a SessionReady listener", function()
		PlayerSession.SessionReady:Connect(function(ready: Session)
			players:leave(ready.player)
		end)
		local player = players:join(406)

		store:answer()

		expect(PlayerSession.get(player)).toBeNil()
		expect(store:active("Player_406")).toBeNil()
		expect(players:kickMessage(player)).toBeNil()
	end)

	it("ends the session when the player leaves", function()
		local session = joinReady(402)
		local profile = openProfile(402)
		table.insert(profileOf(session).beasts, BEAST)

		players:leave(session.player)

		expect(profile:IsActive()).toBe(false)
		-- The last change went out with the save that ends the session.
		expect(savedBeasts(402)).toEqual({ BEAST })
		expect(players:kickMessage(session.player)).toBeNil()
	end)

	it("keeps what a listener of SessionClosing writes on the way out", function()
		local session = joinReady(403)
		PlayerSession.SessionClosing:Connect(function(closing: Session)
			table.insert(profileOf(closing).beasts, BEAST)
		end)

		players:leave(session.player)

		expect(savedBeasts(403)).toEqual({ BEAST })
	end)
end)

describe("Persistence when the server closes", function()
	it("ends every session on server close", function()
		local first, second = joinReady(501), joinReady(502)
		local profiles = { openProfile(501), openProfile(502) }
		table.insert(profileOf(first).beasts, BEAST)
		local late = players:join(503)

		-- The store ends its sessions through its own BindToClose; Persistence adds no second one.
		store:close()
		store:answer()

		-- No profile session is left open, each one saved with its last change.
		expect(profiles[1]:IsActive()).toBe(false)
		expect(profiles[2]:IsActive()).toBe(false)
		expect(savedBeasts(501)).toEqual({ BEAST })
		expect(savedBeasts(502)).toEqual({})
		-- All of the above is the store's doing. What Persistence does when it hears each end:
		-- it sends the player out, since nothing they did from here on would be saved, and counts it.
		expect(players:kickMessage(first.player)).toBe(Config.ServerClosingMessage)
		expect(players:kickMessage(second.player)).toBe(Config.ServerClosingMessage)
		expect(Log.counter("Persistence", "session_ended")).toBe(2)
		-- Persistence let go of them: it has nothing left to save or to end when the players go.
		expect(Persistence.saveNow(first)).toBe(false)
		expect(Persistence.saveNow(second)).toBe(false)
		-- The load that was on its way opened nothing and wrote nothing.
		expect(store:saved("Player_503")).toBeNil()
		expect(PlayerSession.get(late)).toBeNil()
	end)
end)

describe("Persistence when the player leaves during the load", function()
	it("drops the load without opening a profile session or kicking", function()
		local player = players:join(601)

		players:leave(player)
		store:answer()

		expect(store:starts("Player_601")).toBe(1)
		expect(store:active("Player_601")).toBeNil()
		-- Never opened, which is more than closed again: the store writes a new profile as soon as
		-- its session starts, and a session opened here would make the player's next server wait.
		expect(store:saved("Player_601")).toBeNil()
		expect(players:kickMessage(player)).toBeNil()
	end)

	it("ends the profile session of a load that comes back after the player left", function()
		-- A store that had already decided to open the session when the player left.
		store.honorsCancel = false
		local player = players:join(602)
		local session = sessionOf(player)

		players:leave(player)
		store:answer()

		expect(store:active("Player_602")).toBeNil()
		expect(session.profile).toBeNil()
		expect(Persistence.saveNow(session)).toBe(false)
	end)

	it("loads the new session of a player who came back before the first load ended", function()
		local gone = players:join(603)
		players:leave(gone)
		local back = players:join(603)

		store:answer()

		expect(sessionOf(back).state).toBe("ready")
		expect(sessionOf(back).profile).toBe(openProfile(603).Data)
		expect(players:kickMessage(back)).toBeNil()
	end)
end)

describe("Persistence.saveNow", function()
	it("saves the profile of a ready session at once and returns true", function()
		local session = joinReady(701)
		table.insert(profileOf(session).beasts, BEAST)

		expect(Persistence.saveNow(session)).toBe(true)

		expect(openProfile(701).saves).toBe(1)
		expect(savedBeasts(701)).toEqual({ BEAST })
	end)

	it("returns false, and saves nothing, while the profile is still loading", function()
		local session = sessionOf(players:join(702))

		expect(Persistence.saveNow(session)).toBe(false)
	end)
end)
