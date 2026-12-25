--!strict
-- Tests for Trip at night: no bar falls by itself from the first second of the night to its dawn, and what
-- the player runs into still takes from it (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER = 8000000001
local SPECIES = "meadow_common"
-- Where the player stands, far from every plot.
local MEADOW = Vector3.new(0, 3, -200)
-- The check of Trip runs every 0.2 s: what a bar may fall before the night holds it.
local CHECK_SECONDS = 0.25

local h: ServerHarness.Harness
local startsAt, endsAt = 0, 0

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	local night = NightRules.at(h.clock:now())
	startsAt, endsAt = night.startsAt, night.endsAt
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function goTo(at: number)
	ServerHarness.run(h, at - h.clock:now())
end

-- The player enters next to a new beast and captures it, which takes 2 s.
local function carry(): Session
	local _, session = ServerHarness.enter(h, USER, MEADOW)
	local beastId = h.ctx.Beasts.spawn(SPECIES, MEADOW + Vector3.new(2, 0, 0))
	assert(ServerHarness.act(h, session, "CaptureStart", { beastId = beastId }).ok, "no capture")
	h.clock:advance(Trip.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId }).ok, "no capture")
	return session
end

-- The bar the player of `session` carries, now, and how fast it falls.
local function meter(session: Session): (number, number)
	local bar = h.ctx.Trip.metersOf(session)[1]
	return SleepRules.meterAt(bar, h.clock:now()), bar.rate
end

describe("Trip at night", function()
	it("keeps a bar as it is from the night to its dawn, and lets it fall again after", function()
		goTo(startsAt - 10)
		local session = carry()
		local _, rate = meter(session)
		goTo(startsAt)
		local before = meter(session)
		goTo(endsAt - 0.1)
		expect(before - meter(session) <= rate * CHECK_SECONDS).toBe(true)

		goTo(endsAt + 5)
		local after, now = meter(session)
		expect(now).toBeCloseTo(rate)
		expect(math.abs(before - after - rate * 5) <= 2 * rate * CHECK_SECONDS).toBe(true)
	end)

	it("takes from it what a pothole takes, at night too", function()
		goTo(startsAt - 5)
		local session = carry()
		goTo(startsAt + 1)
		local before = meter(session)
		h.ctx.Hazards.Bumped:Fire(session, "pothole")
		goTo(endsAt - 1)
		expect(before - meter(session)).toBeCloseTo(Trip.Bumps.pothole)
	end)

	it("holds a beast captured in the middle of the night", function()
		goTo(startsAt + 5)
		local session = carry()
		goTo(endsAt - 1)
		expect(Trip.SleepMax - meter(session) < 1).toBe(true)
	end)
end)

describe("Trip at night and its bumps", function()
	local function ram(session: Session, times: number)
		for _ = 1, times do
			h.ctx.Hazards.Bumped:Fire(session, "ram")
		end
	end

	it("never wakes a beast, however many there are, until it dawns", function()
		goTo(startsAt - 5)
		local session = carry()
		goTo(startsAt + 1)
		ram(session, 10)
		expect((meter(session))).toBeCloseTo(Trip.ProtectedSleep)
		goTo(endsAt - 0.5)
		expect((meter(session))).toBeCloseTo(Trip.ProtectedSleep)

		goTo(endsAt + 0.5)
		ram(session, 1)
		expect((meter(session))).toBe(0)
	end)

	it("leaves one that was about to wake up as it was", function()
		goTo(startsAt - 3)
		local session = carry()
		ram(session, 4)
		h.ctx.Hazards.Bumped:Fire(session, "pothole")
		goTo(startsAt + 1)
		local before = meter(session)
		expect(before > 0 and before < Trip.ProtectedSleep).toBe(true)
		ram(session, 1)
		expect((meter(session))).toBeCloseTo(before)
	end)
end)
