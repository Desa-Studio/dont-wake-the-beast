--!strict
-- Tests for Movement with the Speed of the player: the walk speed follows the Speed the Treadmill
-- holds, and a player who trains stands still on the belt (decisions D57 and D71). The first player
-- to enter gets plot 1, whose treadmill is at x = -161, z = 15.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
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

local USER_ID = 8000000001
-- On the own treadmill of plot 1, short of its centre.
local ON_TREADMILL = Vector3.new(-161, 3, 12)
-- A step a little longer than CheckSeconds, so that it always runs one check.
local CYCLE_SECONDS = Config.CheckSeconds * 1.25

local h: ServerHarness.Harness?

local function harness(): ServerHarness.Harness
	return assert(h, "expected a booted harness")
end

-- Boots every service, or the ones of `modules`.
local function boot(modules: { any }?): ServerHarness.Harness
	local booted = ServerHarness.boot(if modules then { modules = modules } else nil)
	h = booted
	return booted
end

-- A player on their own treadmill, with `fields` saved over the template when given.
local function enter(fields: PenSteps.Saved?): (Player, Session)
	if fields then
		harness().store:seed(PenSteps.keyOf(USER_ID), PenSteps.profile(fields))
	end
	return ServerHarness.enter(harness(), USER_ID, ON_TREADMILL)
end

-- The walk speed of the character `player` has now.
local function walkSpeedOf(player: Player): number
	local character = assert(player.Character, "expected a character")
	return assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid").WalkSpeed
end

-- Runs one check of Movement.
local function cycle()
	ServerHarness.step(harness(), CYCLE_SECONDS)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = nil
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("Movement with the Speed of the player", function()
	it("walks at twice the base speed with 2,000 Speed", function()
		boot()
		local player = enter({ speed = 2000 })

		cycle()

		expect(walkSpeedOf(player)).toBe(32)
	end)

	it("walks faster as soon as Speed grows", function()
		local hh = boot()
		local player, session = enter()
		cycle()
		expect(walkSpeedOf(player)).toBe(16)

		hh.ctx.Treadmill.addSpeed(session, 2000)
		cycle()

		expect(walkSpeedOf(player)).toBe(32)
	end)

	it("walks at the speed of a new player without Treadmill in the context", function()
		boot({ "PlayerSession", "NetRouter", "Persistence", "Movement", FakeTrip.new() })
		local player = enter({ speed = 2000 })

		cycle()

		expect(walkSpeedOf(player)).toBe(16)
	end)
end)

describe("Movement with a broken Speed", function()
	it("walks at the speed of a new player with a Speed that is not a number", function()
		boot()
		local player, session = enter({ speed = 2000 })
		cycle()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local failed = Log.counter("Movement", "check_failed")

		-- What no Treadmill write lets through, as a bug elsewhere would leave it.
		assert(session.profile, "expected a profile").speed = 0 / 0
		cycle()

		expect(walkSpeedOf(player)).toBe(16)
		expect(Log.counter("Movement", "check_failed")).toBe(failed)
	end)
end)

describe("Movement while training", function()
	it("stands still while training and walks again after", function()
		local hh = boot()
		local player, session = enter()

		expect(ServerHarness.act(hh, session, "TreadmillMount", {}).ok).toBe(true)
		cycle()
		expect(walkSpeedOf(player)).toBe(0)

		expect(ServerHarness.act(hh, session, "TreadmillDismount", {}).ok).toBe(true)
		cycle()

		-- A little above 16: the Speed gained on the belt counts already.
		local speed = hh.ctx.Treadmill.speedOf(session)
		expect(speed > 0).toBe(true)
		expect(walkSpeedOf(player)).toBeCloseTo(MovementRules.walkSpeed(speed), 3)
	end)
end)
