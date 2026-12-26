--!strict
-- Tests for PlayerStateSync when the transport refuses one key: the other keys still arrive, and
-- the refused key stays pending until a flush gets it through (closes the gap of decision D48).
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
-- The beast waiting in the player's arms; the transport double refuses any message that holds it.
local WAITING = { species = "meadow_rare", mutation = "Golden" }

local PlayerStateSync: Context.PlayerStateSync
local PlayerSession: Context.PlayerSessionService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local players: FakePlayers.FakePlayers
local clock: FakeClock.FakeClock
-- Every message the transport took, in order.
local sent: { unknown }
-- While true the transport throws, as FireClient does with a value it cannot send, on any message
-- that carries the key `fullPen`.
local refusesFullPen: boolean

-- Whether `message` carries a value for `key`.
local function carries(message: unknown, key: string): boolean
	-- Reason: the double reads the message PlayerStateSync built, whose shape the type fixes.
	local values = (message :: Context.StateMessage).values
	return values[key] ~= nil
end

local function boot()
	sent, refusesFullPen = {}, true
	clock = FakeClock.new(500)
	local deps: Context.ServerDeps = {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		frame = Signal.new(),
		net = {
			onAction = function() end,
			sendState = function(_player: Player, message: unknown)
				if refusesFullPen and carries(message, "fullPen") then
					error("transport refused the value")
				end
				table.insert(sent, message)
			end,
			sendNotice = function() end,
		},
		humanoidEvents = FakeHumanoidEvents.new():asEvents(),
	}
	Lifecycle.run({ PlayerSession, PlayerStateSync }, deps)
end

-- Joins a player whose profile is already loaded.
local function joinReady(userId: number): Session
	local session = PlayerSession.get(players:join(userId))
	assert(session, "expected an open session for the player")
	PlayerSession.markReady(session, PROFILE)
	return session
end

-- Runs the flush the frame loop would run at the clock's time.
local function flush()
	PlayerStateSync.flush(clock:now())
end

-- What one message looks like on the wire.
local function message(values: { [string]: unknown })
	return { values = values, cleared = {} }
end

beforeEach(function()
	-- The modules keep their state in the module, so every test loads fresh copies.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync)
	players = FakePlayers.new()
	boot()
end)

describe("PlayerStateSync when one key cannot be sent", function()
	it(
		"when one key cannot be sent, the others still reach the client in the same flush",
		function()
			jest.spyOn(Log, "warn").mockImplementation(function() end)
			local session = joinReady(1)
			PlayerStateSync.set(session, "coins", 5)
			PlayerStateSync.set(session, "fullPen", WAITING)

			flush()

			expect(sent).toEqual({ message({ coins = 5 }) })
		end
	)

	it("counts and names the key that could not be sent", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local session = joinReady(1)
		PlayerStateSync.set(session, "coins", 5)
		PlayerStateSync.set(session, "fullPen", WAITING)

		flush()

		expect(Log.counter("PlayerStateSync", "send_failed")).toBe(1)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(warn.mock.calls[1][2]).toContain('"fullPen"')
		expect(warn.mock.calls[1][2]).toContain("transport refused")
	end)

	it("sends a key that failed again on the next flush", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local session = joinReady(1)
		PlayerStateSync.set(session, "coins", 5)
		PlayerStateSync.set(session, "fullPen", WAITING)
		flush()

		-- Nobody writes the key again: the transport simply takes it this time.
		refusesFullPen = false
		clock:advance(1)
		flush()

		expect(sent).toEqual({ message({ coins = 5 }), message({ fullPen = WAITING }) })
	end)
end)

describe("PlayerStateSync while a key keeps failing", function()
	it("counts and warns once until the key gets through, then once again", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local session = joinReady(1)
		PlayerStateSync.set(session, "fullPen", WAITING)
		-- Retried on every flush that is due: three failures in a row are one problem.
		for _ = 1, 3 do
			flush()
			clock:advance(1)
		end
		expect(Log.counter("PlayerStateSync", "send_failed")).toBe(1)
		expect(warn).toHaveBeenCalledTimes(1)

		refusesFullPen = false
		flush()
		refusesFullPen = true
		clock:advance(1)
		PlayerStateSync.set(session, "fullPen", { species = "meadow_common" })
		flush()

		expect(Log.counter("PlayerStateSync", "send_failed")).toBe(2)
		expect(warn).toHaveBeenCalledTimes(2)
	end)
end)
