--!strict
-- Tests for PlayerStateSync: each player's own state reaches that player's client, and only it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Sent = { player: Player, message: unknown }

local PlayerStateSync: Context.PlayerStateSync
local PlayerSession: Context.PlayerSessionService
local players: FakePlayers.FakePlayers
local clock: FakeClock.FakeClock
-- Every message handed to the transport, in order.
local sent: { Sent }

local function boot()
	-- The doubles write to locals of this boot, not to the file's variables: `start` hooks the
	-- module to the engine's frame loop, and a copy left over from an earlier test must not be
	-- able to write into this test's list.
	local outbox: { Sent } = {}
	local time = FakeClock.new(500)
	sent, clock = outbox, time
	local deps: Context.ServerDeps = {
		players = players:asService(),
		clock = function()
			return time:now()
		end,
		net = {
			onAction = function() end,
			sendState = function(player: Player, message: unknown)
				table.insert(outbox, { player = player, message = message })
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
	session.state = "ready"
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

		session.state = "ready"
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
		session.state = "closing"
		PlayerStateSync.set(session, "cargo", "b1")

		-- Had the value been kept, it would leave now.
		session.state = "ready"
		flush()

		expect(sent).toEqual({})
	end)
end)
