--!strict
-- Tests for the watch of Movement (decision D57): a player who carries a beast and moves farther
-- than any walk could, as the server sees it, is put back; three times in 10 s ends the trip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeTrip = require(ReplicatedStorage.Tests.fakes.FakeTrip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local SCOPE = "Movement"
local USER_ID = 8000000001
local START = Vector3.new(0, 3, -200)
-- A step a little longer than CheckSeconds, so that it always runs one check.
local CYCLE_SECONDS = Config.CheckSeconds * 1.25
-- What the server pushes a character by in Studio: no walk covers it in one check.
local PUSH = Vector3.new(60, 0, 0)
local WEIGHT = 8

local h: ServerHarness.Harness
local trip: FakeTrip.FakeTrip
-- Reason: required after `jest.resetModules`, so it is the copy the services count on.
local Log: any

-- Runs one check of Movement.
local function cycle()
	ServerHarness.step(h, CYCLE_SECONDS)
end

-- A player standing in Meadow with a beast in their arms, past the grace of their first
-- character and already seen there by a check.
local function carrying(): (Player, Session)
	local player, session = ServerHarness.enter(h, USER_ID, START)
	trip.setLoad(session, { weight = WEIGHT, restless = false })
	ServerHarness.run(h, Config.RespawnGraceSeconds)
	cycle()
	return player, session
end

-- Moves the character of `player` by `by` from the server, without telling Movement, and runs a
-- check `seconds` after the last one.
local function shove(player: Player, by: Vector3, seconds: number)
	local character = assert(player.Character, "expected a character")
	character:PivotTo(character:GetPivot() + by)
	ServerHarness.step(h, seconds)
end

-- Moves the character of `player` by PUSH and runs the next check.
local function push(player: Player)
	shove(player, PUSH, CYCLE_SECONDS)
end

local function positionOf(session: Session): Vector3?
	return h.ctx.Movement.positionOf(session)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	trip = FakeTrip.new()
	h = ServerHarness.boot({
		modules = { "PlayerSession", "NetRouter", "Persistence", "Movement", trip },
	})
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Movement watch on an impossible move", function()
	it(
		"puts back a carrying player who moved farther than possible and counts a warning",
		function()
			local player, session = carrying()

			push(player)

			expect(positionOf(session)).toEqual(START)
			expect(Log.counter(SCOPE, "impossible_move")).toBe(1)
			expect(#trip.cancelled).toBe(0)
		end
	)

	it("cancels the trip at the third warning within 10 s and logs it", function()
		local player, session = carrying()

		for _ = 1, Config.MoveWarnings do
			push(player)
		end

		expect(#trip.cancelled).toBe(1)
		expect(trip.cancelled[1]).toBe(session)
		expect(Log.counter(SCOPE, "trip_cancelled")).toBe(1)
	end)

	it("forgets warnings older than 10 s", function()
		local player = carrying()
		push(player)
		push(player)

		ServerHarness.run(h, Config.MoveWarnSeconds)
		push(player)

		expect(Log.counter(SCOPE, "impossible_move")).toBe(3)
		expect(#trip.cancelled).toBe(0)
	end)
end)

describe("Movement watch put-backs", function()
	it("fires PutBack when it puts a player back", function()
		local player, session = carrying()
		local fired: { Session } = {}
		h.ctx.Movement.PutBack:Connect(function(who: Session)
			table.insert(fired, who)
		end)

		push(player)

		expect(#fired).toBe(1)
		expect(fired[1]).toBe(session)
	end)
end)

describe("Movement.hasWalked", function()
	it("is false from a jump no walk explains until the check puts the player back", function()
		local player, session = carrying()
		expect(h.ctx.Movement.hasWalked(session)).toBe(true)

		-- Whoever asks may run before the check of Movement (D125).
		ServerHarness.moveTo(h, player, START + PUSH)
		expect(h.ctx.Movement.hasWalked(session)).toBe(false)

		cycle()
		expect(positionOf(session)).toEqual(START)
		expect(h.ctx.Movement.hasWalked(session)).toBe(true)
	end)

	it("changes nothing by being asked, and takes a walk and a teleport for good", function()
		local player, session = carrying()
		ServerHarness.moveTo(h, player, START + Vector3.new(3, 0, 0))
		expect(h.ctx.Movement.hasWalked(session)).toBe(true)

		h.ctx.Movement.teleport(session, CFrame.new(START + PUSH))
		for _ = 1, 3 do
			expect(h.ctx.Movement.hasWalked(session)).toBe(true)
		end
		expect(Log.counter(SCOPE, "impossible_move")).toBe(0)
	end)
end)

describe("Movement watch cancel warning", function()
	it(
		"says in the cancel warning each move, its seconds and that no teleport came first",
		function()
			local player = carrying()
			local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

			for _ = 1, Config.MoveWarnings do
				push(player)
			end

			expect(warn).toHaveBeenCalledTimes(1)
			expect(warn).toHaveBeenCalledWith(
				SCOPE,
				expect.stringContaining("60.0 studs in 0.25 s")
			)
			expect(warn).toHaveBeenCalledWith(
				SCOPE,
				expect.stringContaining("no Movement.teleport")
			)
		end
	)

	it("says in the cancel warning that a Movement.teleport came first", function()
		local player, session = carrying()
		h.ctx.Movement.teleport(session, CFrame.new(START))
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

		for _ = 1, Config.MoveWarnings do
			push(player)
		end

		expect(warn).toHaveBeenCalledWith(
			SCOPE,
			expect.stringContaining("the last Movement.teleport was")
		)
	end)
end)

describe("Movement watch on moves that are not cheating", function()
	it("does not count the first 2 s after a respawn", function()
		local player, session = carrying()
		h.players:spawn(player, START)
		cycle()

		push(player)

		expect(positionOf(session)).toEqual(START + PUSH)
		expect(Log.counter(SCOPE, "impossible_move")).toBe(0)
	end)

	it("does not count a teleport made through Movement.teleport", function()
		local _, session = carrying()

		h.ctx.Movement.teleport(session, CFrame.new(START + PUSH))
		cycle()
		cycle()

		expect(positionOf(session)).toEqual(START + PUSH)
		expect(Log.counter(SCOPE, "impossible_move")).toBe(0)
	end)

	it("watches nobody who carries nothing", function()
		local player, session = ServerHarness.enter(h, USER_ID, START)
		cycle()

		for _ = 1, Config.MoveWarnings do
			push(player)
		end

		expect(positionOf(session)).toEqual(START + PUSH * Config.MoveWarnings)
		expect(Log.counter(SCOPE, "impossible_move")).toBe(0)
		expect(#trip.cancelled).toBe(0)
	end)
end)

describe("Movement watch around a capture", function()
	it("a teleport right before a capture never counts as a warning", function()
		local _, session = ServerHarness.enter(h, USER_ID, START)
		ServerHarness.run(h, Config.RespawnGraceSeconds)
		cycle()

		h.ctx.Movement.teleport(session, CFrame.new(START + PUSH))
		-- The capture lands before the next check sees the player there.
		trip.setLoad(session, { weight = WEIGHT, restless = false })
		ServerHarness.run(h, Config.MoveWarnSeconds)

		expect(positionOf(session)).toEqual(START + PUSH)
		expect(Log.counter(SCOPE, "impossible_move")).toBe(0)
		expect(#trip.cancelled).toBe(0)
	end)
end)

describe("Movement watch on a session that throws", function()
	it(
		"skips and counts a session whose load cannot be read, and still checks the others",
		function()
			local _, broken = ServerHarness.enter(h, USER_ID, START)
			local player, session = ServerHarness.enter(h, USER_ID + 1, START)
			trip.setLoad(session, { weight = WEIGHT, restless = false })
			ServerHarness.run(h, Config.RespawnGraceSeconds)
			cycle()
			trip.breakLoad(broken)
			jest.spyOn(Log, "warn").mockImplementation(function() end)

			push(player)

			expect(Log.counter(SCOPE, "check_failed")).toBe(1)
			expect(positionOf(session)).toEqual(START)
			expect(Log.counter(SCOPE, "impossible_move")).toBe(1)
		end
	)

	it("warns once for a session that keeps throwing", function()
		local _, broken = ServerHarness.enter(h, USER_ID, START)
		cycle()
		trip.breakLoad(broken)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

		cycle()
		cycle()

		expect(Log.counter(SCOPE, "check_failed")).toBe(2)
		expect(warn).toHaveBeenCalledTimes(1)
	end)
end)

describe("Movement watch on moves that only look fast", function()
	it("does not count a fall", function()
		local player, session = carrying()

		shove(player, Vector3.new(0, -60, 0), CYCLE_SECONDS)

		expect(positionOf(session)).toEqual(START - Vector3.new(0, 60, 0))
		expect(Log.counter(SCOPE, "impossible_move")).toBe(0)
	end)

	it("gives a check that comes late the distance its time allows", function()
		local player, session = carrying()

		-- A server frame two seconds long: 60 studs is less than a walk at top speed.
		shove(player, PUSH, 2)

		expect(positionOf(session)).toEqual(START + PUSH)
		expect(Log.counter(SCOPE, "impossible_move")).toBe(0)
	end)
end)
