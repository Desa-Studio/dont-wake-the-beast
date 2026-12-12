--!strict
-- Tests for PlayerStateSync: each player's own state reaches that player's client, and only it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Sent = { player: Player, message: unknown }

local PROFILE: Profile.Profile = { version = 1, createdAt = 0, beasts = {} }

local PlayerStateSync: Context.PlayerStateSync
local PlayerSession: Context.PlayerSessionService
local players: FakePlayers.FakePlayers
local clock: FakeClock.FakeClock
-- Every message the transport took, in order.
local sent: { Sent }
-- The players whose messages the transport refuses by throwing, as FireClient does with a value
-- it cannot send; and how many times it was asked to send to each player.
local refused: { [Player]: true }
local attempts: { [Player]: number }
-- The double of the engine's frame signal: a test fires it instead of waiting for a frame.
local frame: Packages.Signal<number>
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

local function boot()
	sent, refused, attempts = {}, {}, {}
	clock = FakeClock.new(500)
	frame = Signal.new()
	local deps: Context.ServerDeps = {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		frame = frame,
		net = {
			onAction = function() end,
			sendState = function(player: Player, message: unknown)
				attempts[player] = (attempts[player] or 0) + 1
				if refused[player] then
					error("transport refused the value")
				end
				table.insert(sent, { player = player, message = message })
			end,
			sendNotice = function() end,
		},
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
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync)
	players = FakePlayers.new()
	boot()
end)

describe("PlayerStateSync.flush", function()
	it("sends only the keys that changed since the last flush", function()
		local session = joinReady(1)
		PlayerStateSync.set(session, "cargo", "b1")
		PlayerStateSync.set(session, "pen", { "b2" })
		flush()

		clock:advance(1)
		PlayerStateSync.set(session, "cargo", "b3")
		flush()

		expect(sent).toEqual({
			{ player = session.player, message = message({ cargo = "b1", pen = { "b2" } }) },
			{ player = session.player, message = message({ cargo = "b3" }) },
		})
	end)

	it("sends nothing when no key changed since the last flush", function()
		local session = joinReady(1)
		PlayerStateSync.set(session, "cargo", "b1")
		flush()

		clock:advance(1)
		flush()
		-- The value the key already has is not a change.
		PlayerStateSync.set(session, "cargo", "b1")
		clock:advance(1)
		flush()

		expect(#sent).toBe(1)
	end)
end)

describe("PlayerStateSync.flush by kind of value", function()
	it("counts a table as changed every time it is set", function()
		local session = joinReady(1)
		local pen = { "b1" }
		PlayerStateSync.set(session, "pen", pen)
		flush()

		-- The same table, changed inside: only the service that owns it knows.
		table.insert(pen, "b2")
		PlayerStateSync.set(session, "pen", pen)
		clock:advance(1)
		flush()

		expect(#sent).toBe(2)
		expect(sent[2].message).toEqual(message({ pen = { "b1", "b2" } }))
	end)

	it("lists as cleared a key that was set to nil", function()
		local session = joinReady(1)
		PlayerStateSync.set(session, "cargo", "b1")
		PlayerStateSync.set(session, "pen", { "b2" })
		flush()

		clock:advance(1)
		PlayerStateSync.set(session, "cargo", nil)
		flush()

		expect(sent[2].message).toEqual(message({}, { "cargo" }))
	end)
end)

describe("PlayerStateSync.flush by player", function()
	it("sends at most one message per 0.1 s per player", function()
		local session = joinReady(1)
		PlayerStateSync.set(session, "cargo", "b1")
		flush()

		-- 0.0625 s later the change waits...
		clock:advance(0.0625)
		PlayerStateSync.set(session, "cargo", "b2")
		flush()
		expect(#sent).toBe(1)
		-- ...while the first message of another player leaves at once.
		local other = joinReady(2)
		PlayerStateSync.set(other, "cargo", "b9")
		flush()
		expect(#sent).toBe(2)

		-- At 0.125 s it leaves, with the value the key has by then.
		PlayerStateSync.set(session, "cargo", "b3")
		clock:advance(0.0625)
		flush()

		expect(#sent).toBe(3)
		expect(sent[3]).toEqual({ player = session.player, message = message({ cargo = "b3" }) })
	end)

	it("never sends one player's state to another", function()
		local first = joinReady(1)
		local second = joinReady(2)
		PlayerStateSync.set(first, "cargo", "b1")
		PlayerStateSync.set(second, "pen", { "b2" })

		flush()

		expect(#sent).toBe(2)
		expect(sent).toEqual(expect.arrayContaining({
			{ player = first.player, message = message({ cargo = "b1" }) },
			{ player = second.player, message = message({ pen = { "b2" } }) },
		}))
	end)
end)

describe("PlayerStateSync.flush when the transport throws", function()
	it("still sends the other players their state in the same flush", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local broken = joinReady(1)
		local healthy = joinReady(2)
		refused[broken.player] = true
		PlayerStateSync.set(broken, "cargo", "b1")
		PlayerStateSync.set(healthy, "cargo", "b2")

		flush()

		expect(sent).toEqual({ { player = healthy.player, message = message({ cargo = "b2" }) } })
		expect(Log.counter("PlayerStateSync", "send_failed")).toBe(1)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(warn.mock.calls[1][2]).toContain("transport refused")
	end)

	it("drops the message that failed instead of trying it again every frame", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local broken = joinReady(1)
		local healthy = joinReady(2)
		refused[broken.player] = true
		PlayerStateSync.set(broken, "cargo", "b1")
		flush()

		clock:advance(1)
		PlayerStateSync.set(healthy, "cargo", "b2")
		flush()

		expect(attempts[broken.player]).toBe(1)
		expect(sent).toEqual({ { player = healthy.player, message = message({ cargo = "b2" }) } })
	end)

	it("sends the next change of a player whose message failed", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local session = joinReady(1)
		refused[session.player] = true
		PlayerStateSync.set(session, "cargo", "b1")
		flush()

		refused[session.player] = nil
		clock:advance(1)
		PlayerStateSync.set(session, "cargo", "b2")
		flush()

		expect(sent).toEqual({ { player = session.player, message = message({ cargo = "b2" }) } })
	end)
end)

describe("PlayerStateSync on the frame signal", function()
	it("sends what is pending when the frame signal fires, on the clock of deps", function()
		local session = joinReady(1)
		PlayerStateSync.set(session, "cargo", "b1")

		frame:Fire(1 / 60)
		expect(sent).toEqual({ { player = session.player, message = message({ cargo = "b1" }) } })

		-- The interval between two messages is measured on the clock of deps, not on the frames.
		clock:advance(0.0625)
		PlayerStateSync.set(session, "cargo", "b2")
		frame:Fire(1 / 60)
		expect(#sent).toBe(1)

		clock:advance(0.0625)
		frame:Fire(1 / 60)
		expect(#sent).toBe(2)
		expect(sent[2].message).toEqual(message({ cargo = "b2" }))
	end)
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
			PlayerStateSync.set(session, "coins", 5)
		end).toThrow("coins")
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
