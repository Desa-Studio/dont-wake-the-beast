--!strict
-- Tests for Trip, the protection the tutorial asks for (decision D90): the bars of the cargo stop
-- at ProtectedSleep instead of reaching 0, until the trip ends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local LONG_SECONDS = EscapeSteps.LONG_SECONDS

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	h.marketplace:sell("SecondChance")
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The player of `session` loads a beast of `species` and Trip is asked to protect it.
local function protect(session: Session, species: string): string
	local beastId = CartSteps.capture(h, session, species)
	h.ctx.Trip.setEscapeProtection(session, true)
	return beastId
end

describe("A protected cargo", function()
	it("stops at 15", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = protect(session, EscapeSteps.RARE)

		ServerHarness.run(h, LONG_SECONDS)

		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(ServerHarness.stateCount(h, player, "escape")).toBe(0)
	end)

	it("survives a pothole that would empty it", function()
		local _, session = PenSteps.seeded(h, A, {})
		local beastId = protect(session, EscapeSteps.COMMON)
		ServerHarness.run(h, LONG_SECONDS)

		h.ctx.Hazards.bump(session, "ram")
		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		h.ctx.Hazards.bump(session, "ram")
		EscapeSteps.settle(h)

		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
	end)
end)

describe("A protected cargo that is calmed or no longer protected", function()
	it("falls again after a Calm, down to 15", function()
		local _, session = PenSteps.seeded(h, A, {})
		protect(session, EscapeSteps.COMMON)
		ServerHarness.run(h, LONG_SECONDS)

		expect(ServerHarness.act(h, session, "CalmStart", {}).ok).toBe(true)
		ServerHarness.run(h, 2.4)
		local calmed = CartSteps.bar(h, session, 1)
		expect(calmed > TripConfig.ProtectedSleep + 30).toBe(true)
		ServerHarness.run(h, 3)
		expect(CartSteps.bar(h, session, 1) < calmed - 4).toBe(true)
		ServerHarness.run(h, LONG_SECONDS)

		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
	end)

	it("may be asked for again and stops when it is turned off", function()
		local _, session = PenSteps.seeded(h, A, {})
		local beastId = protect(session, EscapeSteps.COMMON)
		h.ctx.Trip.setEscapeProtection(session, true)
		ServerHarness.run(h, LONG_SECONDS)

		h.ctx.Trip.setEscapeProtection(session, false)
		ServerHarness.run(h, 10)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)
end)

describe("The protection after the trip", function()
	it("ends with the trip", function()
		local _, session = PenSteps.seeded(h, A, {})
		protect(session, EscapeSteps.COMMON)
		ServerHarness.run(h, LONG_SECONDS)
		CartSteps.home(h, session)
		expect(#h.ctx.Pen.entriesOf(session)).toBe(1)

		local second = EscapeSteps.wake(h, session, EscapeSteps.COMMON)

		expect(EscapeSteps.stateOf(h, second)).toBe("Loose")
	end)

	it("lets the bar of the next beast fall", function()
		local _, session = PenSteps.seeded(h, A, {})
		protect(session, EscapeSteps.COMMON)
		ServerHarness.run(h, LONG_SECONDS)
		h.ctx.Trip.cancel(session)

		CartSteps.capture(h, session, EscapeSteps.COMMON)
		ServerHarness.run(h, 5)

		expect(CartSteps.bar(h, session, 1) < 92).toBe(true)
	end)

	it("cannot be asked for without cargo", function()
		local _, session = PenSteps.seeded(h, A, {})
		h.ctx.Trip.setEscapeProtection(session, true)

		local beastId = EscapeSteps.wake(h, session, EscapeSteps.COMMON)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)
end)

describe("A protected cargo in a cart", function()
	it("puts its beasts back to 15 and takes no more from the cage", function()
		local _, session = CartSteps.enter(h, A)
		EscapeSteps.load(h, session, EscapeSteps.COMMON)
		h.ctx.Trip.setEscapeProtection(session, true)
		EscapeSteps.settle(h)
		local cage = CartSteps.cage(h, session)
		expect(cage > 0).toBe(true)

		ServerHarness.run(h, LONG_SECONDS)

		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(CartSteps.cage(h, session)).toBe(cage)
		expect(h.ctx.Trip.countOf(session)).toBe(2)
	end)
end)
