--!strict
-- Tests for the way out of a player when a service fails (R001-T115): a cleanup that throws, or that
-- never returns, stops only itself. The profile is saved and given back all the same, so the player
-- can come back at once, and the server can close.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A, B = 8000000001, 8000000002
local SPAWN = Vector3.new(0, 3, 0)
local COINS = 77

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	jest.spyOn(Log, "warn").mockImplementation(function() end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function throws(): ()
	error("a cleanup that breaks")
end

local function neverReturns(): ()
	coroutine.yield()
end

-- An object that a service hangs from the session, which goes with `destroy`.
-- Reason: Trove's `T & Trackable` parameter rejects a plain table literal under the new solver.
local function object(destroy: () -> ()): any
	return { Destroy = destroy }
end

-- A player enters while a service hangs `item` from the session, before the profile loads as every
-- service does, and earns COINS that nothing has saved yet.
local function enterWith(userId: number, item: any): (Player, Session)
	local connection = h.ctx.PlayerSession.observe(function(session: Session)
		if session.userId == userId then
			session.trove:Add(item)
		end
	end)
	local player, session = ServerHarness.enter(h, userId, SPAWN)
	connection:Disconnect()
	assert(session.profile, "expected a profile").coins = COINS
	return player, session
end

-- The player is out, and the store has what they earned and holds their profile for nobody.
local function expectSaved(player: Player, userId: number)
	expect(h.ctx.PlayerSession.get(player)).toBeNil()
	expect(PenSteps.saved(h, userId).coins).toBe(COINS)
	expect(h.store:active(PenSteps.keyOf(userId))).toBeNil()
end

describe("A cleanup that throws", function()
	it("runs the other cleanups when one throws", function()
		local player, session = enterWith(A, object(throws))
		session.trove:Add(throws)
		local ran = 0
		session.trove:Add(function()
			ran += 1
		end)
		session.trove:Add(object(function()
			ran += 1
		end))

		h.players:leave(player)

		expect(ran).toBe(2)
		expect(Log.counter("PlayerSession", "cleanup_failed")).toBe(2)
	end)

	it("counts one that throws inside a trove of the session, and runs the rest of it", function()
		-- What Movement, Hazards or Trip hang from the character of the moment.
		local player, session = ServerHarness.enter(h, A, SPAWN)
		local current = session.trove:Extend()
		local ran = 0
		current:Add(object(throws))
		current:Add(throws)
		current:Add(object(function()
			ran += 1
		end))

		h.players:leave(player)

		expect(ran).toBe(1)
		expect(Log.counter("PlayerSession", "cleanup_failed")).toBe(2)
	end)

	it("saves a player when an object of another service throws as it goes", function()
		local player = enterWith(A, object(throws))

		h.players:leave(player)

		expectSaved(player, A)
	end)
end)

describe("A cleanup of Trip that throws", function()
	it("saves a player whose Trip cleanup throws", function()
		local player, session = ServerHarness.enter(h, A, SPAWN)
		PenSteps.carry(h, player, session)
		assert(session.profile, "expected a profile").coins = COINS
		jest.spyOn(h.ctx.Carts, "setCageDamage").mockImplementation(throws)

		h.players:leave(player)

		expectSaved(player, A)
		expect(Log.counter("PlayerSession", "cleanup_failed")).toBe(1)
	end)

	it("lets the others go on with their trips after the Trip cleanup of one throws", function()
		local gone, goneSession = ServerHarness.enter(h, A, SPAWN)
		local stays, session = ServerHarness.enter(h, B, SPAWN)
		PenSteps.carry(h, gone, goneSession)
		local setCageDamage = h.ctx.Carts.setCageDamage
		jest.spyOn(h.ctx.Carts, "setCageDamage").mockImplementation(function(of: Session, lost)
			if of == goneSession then
				throws()
			end
			setCageDamage(of, lost)
		end)
		h.players:leave(gone)
		expect(Log.counter("PlayerSession", "cleanup_failed")).toBe(1)

		ServerHarness.step(h, 1)
		PenSteps.carryHome(h, stays, session)

		expect(#h.ctx.Pen.entriesOf(session)).toBe(1)
	end)
end)

describe("A cleanup that never returns", function()
	it("does not keep the profile of the player who left", function()
		local player = enterWith(A, object(neverReturns))

		h.players:leave(player)

		expectSaved(player, A)
	end)

	it("lets the player come back to the same server with everything", function()
		h.players:leave((enterWith(A, object(neverReturns))))

		local _, back = ServerHarness.enter(h, A, SPAWN)

		expect(assert(back.profile, "expected a profile").coins).toBe(COINS)
	end)

	it("does not keep the profile either when who hears of the way out waits", function()
		h.ctx.PlayerSession.SessionClosing:Connect(neverReturns)
		h.ctx.PlayerSession.SessionClosing:Connect(throws)
		local player = enterWith(A, neverReturns)

		h.players:leave(player)

		expectSaved(player, A)
	end)
end)

describe("The server closes with cleanups that fail", function()
	it("saves everyone and ends every profile session", function()
		local first = enterWith(A, object(neverReturns))
		local second = enterWith(B, object(throws))

		-- What the store's own BindToClose does. It would not come back here if it waited for a cleanup.
		h.store:close()

		expectSaved(first, A)
		expectSaved(second, B)
	end)

	it("has nothing left to end for a player who left before", function()
		h.players:leave((enterWith(A, object(neverReturns))))
		local ended = Log.counter("Persistence", "session_ended")

		h.store:close()

		expect(Log.counter("Persistence", "session_ended")).toBe(ended)
	end)
end)
