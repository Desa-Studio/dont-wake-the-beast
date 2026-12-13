--!strict
-- Tests for Trip, Calm: 2 s standing still raise the lowest bar of a cargo, the own or that of a
-- player nearby, and the bars stop while it lasts (decision D58). A Calm that does not complete
-- spends nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Harness = ServerHarness.Harness
type Session = Context.Session

local SPECIES = "meadow_common"
local DRAIN = BeastRegistry.get(SPECIES).sleepDrain
-- Where the players stand, far from every plot: each one 6 studs further along x.
local MEADOW = Vector3.new(0, 3, -200)
local SPACING = 6
-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25
-- Far more checks than a Calm of 2 s needs.
local MAX_CYCLES = 20

-- The users of the tests: A and B stand 6 studs apart.
local A = 8000000001
local B = 8000000002

local h: Harness

-- Where the player `userId` enters.
local function spotOf(userId: number): Vector3
	return MEADOW + Vector3.new((userId % 10) * SPACING, 0, 0)
end

-- The player `userId` enters next to a new beast and captures it.
local function carry(harness: Harness, userId: number): (Player, Session, string)
	local player, session = ServerHarness.enter(harness, userId, spotOf(userId))
	local beastId = harness.ctx.Beasts.spawn(SPECIES, spotOf(userId) + Vector3.new(0, 0, 2))
	local args = { beastId = beastId }
	assert(ServerHarness.act(harness, session, "CaptureStart", args).ok, "expected a capture")
	harness.clock:advance(2)
	assert(ServerHarness.act(harness, session, "CaptureFinish", args).ok, "expected a capture")
	return player, session, beastId
end

-- The first bar the player of `session` carries, at the harness's time.
local function meter(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- How fast the first bar of `session` falls now.
local function rateOf(session: Session): number
	return h.ctx.Trip.metersOf(session)[1].rate
end

-- Runs the harness until the lowest bar of `session` is `value`.
local function barAt(harness: Harness, session: Session, value: number)
	ServerHarness.run(harness, (meter(session) - value) / rateOf(session))
end

-- The player of `session` runs into `kind`.
local function bump(session: Session, kind: TripTypes.Hazard)
	h.ctx.Hazards.Bumped:Fire(session, kind)
end

-- Runs the harness up to the check that completes the Calm of `session`, which spends a charge.
local function calmDone(harness: Harness, session: Session)
	local before = harness.ctx.Trip.calmChargesOf(session)
	for _ = 1, MAX_CYCLES do
		ServerHarness.step(harness, CYCLE_SECONDS)
		if harness.ctx.Trip.calmChargesOf(session) < before then
			return
		end
	end
	error("the Calm never completed")
end

local function calm(session: Session, target: number?): Context.ActionResult
	return ServerHarness.act(h, session, "CalmStart", { targetUserId = target })
end

local function cycle()
	ServerHarness.step(h, CYCLE_SECONDS)
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip Calm on the own cargo", function()
	it("starts with 2 charges", function()
		local player, session = ServerHarness.enter(h, A, spotOf(A))
		ServerHarness.step(h, 0)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		expect(ServerHarness.lastState(h, player, "calmCharges")).toBe(2)
	end)

	it(
		"Calm on a bar at 20 raises it to 55 after 2 s still, and spends one charge (E04)",
		function()
			local player, session = carry(h, A)
			barAt(h, session, 20)
			expect(calm(session).ok).toBe(true)
			calmDone(h, session)
			expect(meter(session)).toBeCloseTo(55)
			expect(h.ctx.Trip.calmChargesOf(session)).toBe(1)
			ServerHarness.step(h, CYCLE_SECONDS)
			expect(ServerHarness.lastState(h, player, "calm")).toBeNil()
		end
	)

	it("stops the bar while Calm lasts", function()
		local player, session = carry(h, A)
		barAt(h, session, 20)
		calm(session)
		ServerHarness.run(h, 1)
		expect(meter(session)).toBeCloseTo(20)
		local trip = ServerHarness.lastState(h, player, "trip") :: { TripTypes.TripBeast }
		expect(trip[1].rate).toBe(0)
	end)
end)

describe("Trip Calm cancelled", function()
	it("moving before 2 s cancels Calm and keeps the charge (E04)", function()
		local player, session = carry(h, A)
		barAt(h, session, 20)
		calm(session)
		ServerHarness.run(h, 1)
		ServerHarness.moveTo(h, player, spotOf(A) + Vector3.new(2, 0, 0))
		cycle()
		ServerHarness.step(h, CYCLE_SECONDS)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		expect(ServerHarness.lastState(h, player, "calm")).toBeNil()
		expect(h.ctx.Trip.metersOf(session)[1].value).toBeCloseTo(20)
		expect(rateOf(session)).toBe(DRAIN)
	end)

	it("CalmCancel stops a Calm in progress without spending", function()
		local _, session = carry(h, A)
		barAt(h, session, 50)
		calm(session)
		ServerHarness.run(h, 0.5)
		expect(ServerHarness.act(h, session, "CalmCancel", {}).ok).toBe(true)
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
		expect(rateOf(session)).toBe(DRAIN)
	end)
end)

describe("Trip Calm refusals", function()
	it("refuses Calm with no_charges and busy, spending nothing", function()
		local _, session = carry(h, A)
		barAt(h, session, 30)
		calm(session)
		expect(calm(session)).toEqual({ ok = false, code = "busy" })
		calmDone(h, session)
		calm(session)
		calmDone(h, session)
		expect(calm(session)).toEqual({ ok = false, code = "no_charges" })
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(0)
	end)

	it("refuses Calm with nothing_to_calm when every bar is at 100, spending nothing", function()
		local _, session = carry(h, A)
		expect(calm(session)).toEqual({ ok = false, code = "nothing_to_calm" })
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
	end)

	it("refuses to help a player farther than 8 studs with too_far", function()
		local _, target = carry(h, A)
		local _, helper = ServerHarness.enter(h, B, spotOf(A) + Vector3.new(9, 0, 0))
		barAt(h, target, 50)
		expect(calm(helper, A)).toEqual({ ok = false, code = "too_far" })
		expect(h.ctx.Trip.calmChargesOf(helper)).toBe(2)
	end)

	it("refuses to help oneself or a player who is not in the game with not_available", function()
		local _, session = carry(h, A)
		barAt(h, session, 50)
		expect(calm(session, A)).toEqual({ ok = false, code = "not_available" })
		expect(calm(session, 1)).toEqual({ ok = false, code = "not_available" })
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
	end)
end)

describe("Trip Calm on another player", function()
	it(
		"Calm on another player within 8 studs spends the helper's charge on that player's lowest bar",
		function()
			local _, target = carry(h, A)
			local _, helper = ServerHarness.enter(h, B, spotOf(B))
			barAt(h, target, 40)
			expect(calm(helper, A).ok).toBe(true)
			ServerHarness.run(h, 1)
			expect(meter(target)).toBeCloseTo(40)
			calmDone(h, helper)
			expect(meter(target)).toBeCloseTo(75)
			expect({ h.ctx.Trip.calmChargesOf(helper), h.ctx.Trip.calmChargesOf(target) }).toEqual({
				1,
				2,
			})
		end
	)

	it("keeps a bar stopped while two players calm it and resumes it after the last one", function()
		local _, target = carry(h, A)
		local _, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 20)
		calm(target)
		ServerHarness.run(h, 1)
		calm(helper, A)
		calmDone(h, target)
		expect(rateOf(target)).toBe(0)
		expect(meter(target)).toBeCloseTo(55)
		calmDone(h, helper)
		expect(rateOf(target)).toBe(DRAIN)
		expect(meter(target)).toBeCloseTo(90)
	end)

	it("no action of another player lowers a bar", function()
		local _, target = carry(h, A)
		local _, helper = carry(h, B)
		barAt(h, target, 95)
		calm(helper, A)
		bump(helper, "ram")
		calmDone(h, helper)
		expect(meter(target)).toBe(100)
	end)
end)

describe("Trip Calm when someone goes", function()
	it("a target who leaves cancels the help and the helper keeps the charge", function()
		local targetPlayer, target = carry(h, A)
		local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		h.players:leave(targetPlayer)
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(helper)).toBe(2)
		expect(ServerHarness.lastState(h, helperPlayer, "calm")).toBeNil()
	end)

	it("a helper who walks away cancels the help and the target's bar falls again", function()
		local _, target = carry(h, A)
		local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		ServerHarness.moveTo(h, helperPlayer, spotOf(B) + Vector3.new(10, 0, 0))
		ServerHarness.run(h, 3)
		expect(h.ctx.Trip.calmChargesOf(helper)).toBe(2)
		expect({ rateOf(target), meter(target) < 40 }).toEqual({ DRAIN, true })
	end)

	it("a player who leaves while calming spends nothing", function()
		local _, target = carry(h, A)
		local helperPlayer, helper = ServerHarness.enter(h, B, spotOf(B))
		barAt(h, target, 40)
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		h.players:leave(helperPlayer)
		ServerHarness.run(h, 3)
		expect({ rateOf(target), meter(target) < 40 }).toEqual({ DRAIN, true })
	end)
end)
