--!strict
-- Tests for Treadmill: getting on the own treadmill and training on it (decision D71). One loop
-- credits everyone who trains. What stops it is in TreadmillStops.spec. The first player to enter
-- gets plot 1, whose treadmill is at x = -161, z = 15.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeTrip = require(ReplicatedStorage.Tests.fakes.FakeTrip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A, B, C = 8000000001, 8000000002, 8000000003
-- On the own treadmill of plots 1, 2 and 3, short of its centre.
local ON_FIRST = Vector3.new(-161, 3, 12)
local ON_SECOND = Vector3.new(-115, 3, 12)
local ON_THIRD = Vector3.new(-69, 3, 12)
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local h: ServerHarness.Harness?
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

local function harness(): ServerHarness.Harness
	return assert(h, "expected a booted harness")
end

-- Boots every service, or the ones of `modules`.
local function boot(modules: { any }?): ServerHarness.Harness
	local booted = ServerHarness.boot(if modules then { modules = modules } else nil)
	h = booted
	return booted
end

-- A player who enters at `position`, with `fields` saved over the template when given.
local function enter(userId: number, position: Vector3, fields: PenSteps.Saved?): (Player, Session)
	if fields then
		harness().store:seed(PenSteps.keyOf(userId), PenSteps.profile(fields))
	end
	return ServerHarness.enter(harness(), userId, position)
end

local function act(session: Session, name: string): Context.ActionResult
	return ServerHarness.act(harness(), session, name, {})
end

local function treadmill(): Context.TreadmillService
	return harness().ctx.Treadmill
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = nil
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("TreadmillMount", function()
	it("puts a player who mounts their own treadmill on its belt", function()
		local hh = boot()
		local player, session = enter(A, ON_FIRST)
		local changes: { boolean } = {}
		treadmill().TrainingChanged:Connect(function(_session: Session, on: boolean)
			table.insert(changes, on)
		end)
		local mountedAt = hh.clock:now()

		expect(act(session, "TreadmillMount")).toEqual({ ok = true, value = true })
		ServerHarness.step(hh, SEND_SECONDS)

		expect(treadmill().isTraining(session)).toBe(true)
		local position = assert(hh.ctx.Movement.positionOf(session), "expected a character")
		expect({ position.X, position.Y, position.Z }).toEqual({ -161, 3, 15 })
		expect(ServerHarness.lastState(hh, player, "training")).toEqual({
			speed = 0,
			at = mountedAt,
			rate = 5,
			boostedUntil = 0,
		})
		expect(changes).toEqual({ true })
	end)
end)

describe("TreadmillMount refusals", function()
	it("refuses another player's treadmill and a spot too far from the own one (E09)", function()
		local hh = boot()
		local player, session = enter(A, ON_FIRST)
		enter(B, ON_SECOND)

		for _, spot in
			{ Vector3.new(-115, 3, 15), Vector3.new(-161, 3, 27), Vector3.new(-161, 3, 22.5) }
		do
			ServerHarness.moveTo(hh, player, spot)
			expect(act(session, "TreadmillMount")).toEqual({ ok = false, code = "too_far" })
		end
		ServerHarness.run(hh, 3)

		expect(treadmill().isTraining(session)).toBe(false)
		expect(treadmill().speedOf(session)).toBe(0)
	end)

	it("refuses a player who carries a beast", function()
		local trip = FakeTrip.new()
		boot({
			"PlayerSession",
			"NetRouter",
			"PlayerStateSync",
			"Persistence",
			"Wallet",
			"Upgrades",
			"Movement",
			"World",
			trip,
			"Treadmill",
		})
		local _, session = enter(A, ON_FIRST)
		trip.setLoad(session, { weight = 8, restless = false })

		expect(act(session, "TreadmillMount")).toEqual({ ok = false, code = "carrying" })
		expect(treadmill().isTraining(session)).toBe(false)
	end)
end)

describe("Treadmill training", function()
	it("gains 5 Speed a second at level 0 without pressing anything", function()
		local hh = boot()
		local player, session = enter(A, ON_FIRST)

		act(session, "TreadmillMount")
		ServerHarness.run(hh, 10)
		expect(act(session, "TreadmillDismount")).toEqual({ ok = true, value = true })
		ServerHarness.step(hh, SEND_SECONDS)

		expect(treadmill().speedOf(session)).toBeCloseTo(50)
		expect(ServerHarness.lastState(hh, player, "speed")).toBeCloseTo(50)
		expect(ServerHarness.lastState(hh, player, "training")).toBeNil()
	end)

	it("credits every player who trains in one loop", function()
		local hh = boot()
		local _, first = enter(A, ON_FIRST)
		local _, second = enter(B, ON_SECOND)
		local _, idle = enter(C, ON_THIRD)

		act(first, "TreadmillMount")
		act(second, "TreadmillMount")
		for _ = 1, 4 do
			ServerHarness.step(hh, 1)
		end

		-- Nobody got off: what the profiles hold is what the loop credited.
		expect(treadmill().speedOf(first)).toBeCloseTo(20)
		expect(treadmill().speedOf(second)).toBeCloseTo(20)
		expect(treadmill().speedOf(idle)).toBe(0)
	end)
end)

describe("Treadmill training details", function()
	it("counts a player whose credit throws and still credits the others", function()
		local hh = boot()
		local _, broken = enter(A, ON_FIRST)
		local _, fine = enter(B, ON_SECOND)
		act(broken, "TreadmillMount")
		act(fine, "TreadmillMount")
		local before = Log.counter("Treadmill", "tick_failed")

		-- A level the treadmill has no row for, as a bug elsewhere would leave it.
		assert(broken.profile, "expected a profile").rebirths = 99
		ServerHarness.step(hh, 1)

		expect(Log.counter("Treadmill", "tick_failed")).toBe(before + 1)
		expect(treadmill().speedOf(fine)).toBeCloseTo(5)
	end)

	it("answers ok to a dismount without training, and to a second mount", function()
		boot()
		local _, session = enter(A, ON_FIRST)

		expect(act(session, "TreadmillDismount")).toEqual({ ok = true, value = true })
		act(session, "TreadmillMount")
		expect(act(session, "TreadmillMount")).toEqual({ ok = true, value = true })
		expect(treadmill().isTraining(session)).toBe(true)
	end)

	it("gains 12 a second with two rebirths", function()
		local hh = boot()
		local _, session = enter(A, ON_FIRST, { rebirths = 2 })

		act(session, "TreadmillMount")
		ServerHarness.run(hh, 10)
		act(session, "TreadmillDismount")

		expect(treadmill().speedOf(session)).toBeCloseTo(120)
	end)
end)
