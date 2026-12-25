--!strict
-- Tests for Trip, what holds a bar: Soft Grip slows what is loaded after it, and a Calm that does
-- not complete takes from the bar only the seconds in which it alone held the cargo (closes the
-- gap of decision D59).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
local COMMON = "meadow_common"
local DRAIN = BeastRegistry.get(COMMON).sleepDrain
-- The height of a character on the ground.
local GROUND = 3

local h: ServerHarness.Harness

-- The first bar the player of `session` carries, now.
local function bar(session: Session): number
	local view = assert(h.ctx.Trip.metersOf(session)[1], "expected a carried beast")
	return SleepRules.meterAt(view, h.clock:now())
end

local function rateOf(session: Session): number
	return h.ctx.Trip.metersOf(session)[1].rate
end

local function calm(session: Session, target: number?): Context.ActionResult
	return ServerHarness.act(h, session, "CalmStart", { targetUserId = target })
end

local function cancel(session: Session): Context.ActionResult
	return ServerHarness.act(h, session, "CalmCancel", {})
end

-- A point of the delivery zone of the player of `session`, `dz` studs from its centre in depth.
local function nearZone(session: Session, dz: number): Vector3
	local plot = WorldLayout.plot(assert(h.ctx.World.plotOf(session), "expected a plot"))
	local center = plot.delivery.center
	return Vector3.new(center.x, GROUND, center.z + dz)
end

-- A player with a full pen who carries a new Common into the own delivery zone, where it waits.
local function waitingHome(userId: number): (Player, Session)
	local player, session = PenSteps.seeded(h, userId, { beasts = PenSteps.beasts(10, COMMON) })
	PenSteps.carryHome(h, player, session)
	return player, session
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip and Soft Grip", function()
	it("a beast loaded after buying Soft Grip 2 drains 10% slower", function()
		local player, session = PenSteps.seeded(h, A, { coins = 480 })
		ServerHarness.act(h, session, "BuyUpgrade", { name = "SoftGrip" })
		ServerHarness.act(h, session, "BuyUpgrade", { name = "SoftGrip" })

		PenSteps.carry(h, player, session)

		expect(rateOf(session)).toBeCloseTo(DRAIN * 0.9)
	end)

	it("a beast already in the arms keeps its drain when Soft Grip is bought", function()
		local player, session = PenSteps.seeded(h, A, { coins = 120 })
		PenSteps.carry(h, player, session)

		ServerHarness.act(h, session, "BuyUpgrade", { name = "SoftGrip" })

		expect(rateOf(session)).toBe(DRAIN)
	end)
end)

describe("Trip, a Calm cancelled among other holds", function()
	it("a Calm cancelled in the own delivery zone takes nothing from the bar", function()
		local _, session = waitingHome(A)
		local before = bar(session)
		expect(calm(session).ok).toBe(true)
		ServerHarness.run(h, 1)

		cancel(session)

		expect(bar(session)).toBeCloseTo(before)
		expect(rateOf(session)).toBe(0)
	end)

	it("a Calm cancelled after leaving the zone takes only the seconds after leaving", function()
		local _, target = waitingHome(A)
		h.ctx.Movement.teleport(target, CFrame.new(nearZone(target, -2)))
		ServerHarness.run(h, 0.2)
		local _, helper = ServerHarness.enter(h, B, nearZone(target, -4))
		expect(calm(helper, A).ok).toBe(true)
		ServerHarness.run(h, 1)
		h.ctx.Movement.teleport(target, CFrame.new(nearZone(target, -5)))
		-- One frame longer than the check of Trip: the zone lets go of the cargo at this instant.
		ServerHarness.step(h, 0.25)
		local left, atLeave = bar(target), h.clock:now()
		ServerHarness.run(h, 0.6)

		cancel(helper)

		expect(bar(target)).toBeCloseTo(left - DRAIN * (h.clock:now() - atLeave))
		expect(rateOf(target)).toBe(DRAIN)
	end)
end)

describe("Trip, two Calms on one cargo", function()
	it("cancelling one of two Calms on a cargo takes nothing while the other goes on", function()
		local player, target = PenSteps.seeded(h, A, {})
		PenSteps.carry(h, player, target)
		ServerHarness.run(h, (bar(target) - 50) / rateOf(target))
		local character = assert(player.Character, "expected a character")
		local _, helper =
			ServerHarness.enter(h, B, character:GetPivot().Position + Vector3.new(4, 0, 0))
		expect(calm(target).ok).toBe(true)
		expect(calm(helper, A).ok).toBe(true)
		local before = bar(target)
		ServerHarness.run(h, 1)

		cancel(helper)

		expect(bar(target)).toBeCloseTo(before)
		expect(rateOf(target)).toBe(0)
	end)
	it(
		"two Calms cancelled in turns take every second back, so neither keeps the bar stopped",
		function()
			local player, target = PenSteps.seeded(h, A, {})
			PenSteps.carry(h, player, target)
			ServerHarness.run(h, (bar(target) - 50) / rateOf(target))
			local character = assert(player.Character, "expected a character")
			local _, helper =
				ServerHarness.enter(h, B, character:GetPivot().Position + Vector3.new(4, 0, 0))
			local from = h.clock:now()
			expect(calm(target).ok).toBe(true)
			ServerHarness.run(h, 1)
			expect(calm(helper, A).ok).toBe(true)
			-- Each one cancels and starts again while the other still holds the cargo, as often as a helper may.
			for _ = 1, HelpConfig.CutsAllowed - 1 do
				ServerHarness.run(h, 0.9)
				cancel(target)
				expect(calm(target).ok).toBe(true)
				ServerHarness.run(h, 0.9)
				cancel(helper)
				expect(calm(helper, A).ok).toBe(true)
			end
			ServerHarness.run(h, 0.9)

			cancel(target)
			cancel(helper)

			expect(bar(target)).toBeCloseTo(50 - DRAIN * (h.clock:now() - from))
			expect(h.ctx.Trip.calmChargesOf(target)).toBe(2)
		end
	)
end)
