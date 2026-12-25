--!strict
-- Tests for PlayerStateSync: what it keeps of each player's state, the full snapshot a ready
-- session gets, and what it lets go. The sending itself is in PlayerStateSyncSend.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakeHumanoidEvents = require(ReplicatedStorage.Tests.fakes.FakeHumanoidEvents)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Sent = { player: Player, message: unknown }

local PROFILE: Profile.Profile = {
	version = 12,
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

local PlayerStateSync: Context.PlayerStateSync
local PlayerSession: Context.PlayerSessionService
local players: FakePlayers.FakePlayers
local clock: FakeClock.FakeClock
-- Every message the transport took, in order, across players: this spec tests the edge itself.
local sent: { Sent }

local function boot()
	sent = {}
	clock = FakeClock.new(500)
	local deps: Context.ServerDeps = {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		frame = Signal.new(),
		net = {
			onAction = function() end,
			sendState = function(player: Player, message: unknown)
				table.insert(sent, { player = player, message = message })
			end,
			sendNotice = function() end,
		},
		humanoidEvents = FakeHumanoidEvents.new():asEvents(),
	}
	Lifecycle.run({ PlayerSession, PlayerStateSync }, deps)
end

-- Joins a player and returns the session, still loading.
local function join(userId: number): Session
	local session = PlayerSession.get(players:join(userId))
	assert(session, "expected an open session for the player")
	return session
end

-- Joins a player whose profile is already loaded.
local function joinReady(userId: number): Session
	local session = join(userId)
	PlayerSession.markReady(session, PROFILE)
	return session
end

-- Runs the flush the frame loop would run at the clock's time.
local function flush()
	PlayerStateSync.flush(clock:now())
end

-- What one message looks like on the wire.
local function message(values: { [string]: unknown }, cleared: { string }?)
	return { values = values, cleared = cleared or {} }
end

beforeEach(function()
	-- The modules keep their state in the module, so every test loads fresh copies.
	jest.resetModules()
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync)
	players = FakePlayers.new()
	boot()
end)

describe("PlayerStateSync when the session becomes ready", function()
	it("sends a full snapshot when the session becomes ready", function()
		local session = join(1)
		PlayerStateSync.set(session, "cargo", "b1")
		flush()
		clock:advance(1)
		PlayerStateSync.set(session, "pen", { "b2" })
		flush()
		-- Nothing leaves while the profile is loading.
		expect(sent).toEqual({})

		PlayerSession.markReady(session, PROFILE)
		clock:advance(1)
		flush()

		expect(sent).toEqual({
			{ player = session.player, message = message({ cargo = "b1", pen = { "b2" } }) },
		})
	end)
end)

describe("PlayerStateSync.snapshot", function()
	it("sends every key again in the next flush", function()
		local session = joinReady(1)
		PlayerStateSync.set(session, "cargo", "b1")
		PlayerStateSync.set(session, "pen", { "b2" })
		flush()

		PlayerStateSync.snapshot(session)
		clock:advance(1)
		flush()

		expect(#sent).toBe(2)
		expect(sent[2].message).toEqual(message({ cargo = "b1", pen = { "b2" } }))
	end)

	it("sends nothing for a session that never had state", function()
		PlayerStateSync.snapshot(joinReady(1))

		flush()

		expect(sent).toEqual({})
	end)
end)

describe("PlayerStateSync.set", function()
	it("throws on a key that is not in StateKeys", function()
		local session = joinReady(1)

		expect(function()
			PlayerStateSync.set(session, "gems", 5)
		end).toThrow("gems")
	end)

	it("drops the state of a session when its trove is destroyed", function()
		local session = joinReady(1)
		PlayerStateSync.set(session, "cargo", "b1")

		-- What PlayerSession does when the player leaves; the state stays "ready" here so that
		-- only the trove can be what stopped the message.
		session.trove:Destroy()
		flush()

		expect(sent).toEqual({})
	end)

	it("keeps nothing for a session that is closing", function()
		local session = joinReady(1)
		players:leave(session.player)
		-- Where `set` would hang what it keeps, had it kept anything for a player who left.
		local add = jest.spyOn(session.trove, "Add")

		PlayerStateSync.set(session, "cargo", "b1")
		flush()

		expect(add).never.toHaveBeenCalled()
		expect(sent).toEqual({})
	end)
end)
