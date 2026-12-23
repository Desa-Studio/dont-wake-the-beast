--!strict
-- Tests for the check loop of Trip when one player fails (R001-T121): the captures and the deliveries
-- of the others go on, whether that player left with a cleanup that threw or is still there.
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
-- Several checks of Trip (0.2 s each).
local SEVERAL_CHECKS = 2

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local warnings: { string }

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	warnings = {}
	jest.spyOn(Log, "warn").mockImplementation(function(scope: string)
		table.insert(warnings, scope)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The player of `session` catches a beast and takes it home, twice, with checks in between.
local function expectTripsGoOn(player: Player, session: Session)
	for trip = 1, 2 do
		ServerHarness.run(h, SEVERAL_CHECKS)
		PenSteps.carryHome(h, player, session)
		expect(h.ctx.Pen.countOf(session)).toBe(trip)
	end
end

describe("The check loop of Trip", function()
	it("lets go of who left first, so the others go on though its cleanup throws", function()
		local gone, goneSession = ServerHarness.enter(h, A, SPAWN)
		local stays, session = ServerHarness.enter(h, B, SPAWN)
		PenSteps.carry(h, gone, goneSession)
		-- They throw from now on, not only while the player leaves.
		local release, positionOf = h.ctx.Beasts.release, h.ctx.Movement.positionOf
		local looks = 0
		jest.spyOn(h.ctx.Beasts, "release").mockImplementation(function(id, at, lostBy, flight)
			assert(lostBy ~= A, "a cleanup that breaks")
			return release(id, at, lostBy, flight)
		end)
		h.players:leave(gone)
		jest.spyOn(h.ctx.Movement, "positionOf").mockImplementation(function(of: Session)
			looks += if of == goneSession then 1 else 0
			assert(of ~= goneSession, "a session that left")
			return positionOf(of)
		end)

		expect(Log.counter("PlayerSession", "cleanup_failed")).toBe(1)
		expectTripsGoOn(stays, session)
		expect(looks).toBe(0)
	end)

	it("goes on with the others when one player's check throws, and warns once", function()
		local _, broken = ServerHarness.enter(h, A, SPAWN)
		local stays, session = ServerHarness.enter(h, B, SPAWN)
		local isInZone = h.ctx.World.isInDeliveryZone
		jest.spyOn(h.ctx.World, "isInDeliveryZone").mockImplementation(function(of: Session, at)
			assert(of ~= broken, "a check that breaks")
			return isInZone(of, at)
		end)

		expectTripsGoOn(stays, session)

		expect(Log.counter("Trip", "check_failed") > 2).toBe(true)
		expect(warnings).toEqual({ "Trip" })
	end)
end)
