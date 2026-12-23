--!strict
-- Tests for the edges of the treadmill (sprint 4 leftovers of R001-T048 and R001-T052): a dead
-- player does not get on, a training whose tick throws gets the player off, a new character walks
-- at the speed of the rules instead of the belt's 0, and a session the store ended does not stand
-- still on the belt. The first player to enter gets plot 1, whose treadmill is at x = -161, z = 15.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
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

local A = 8000000001
-- On the own treadmill of plot 1, short of its centre.
local ON_TREADMILL = Vector3.new(-161, 3, 12)
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1
-- One check of Movement (CheckSeconds) and no tick of the treadmill (TickSeconds 1).
local ONE_CHECK = 0.2

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

local function act(session: Session, name: string): Context.ActionResult
	return ServerHarness.act(h, session, name, {})
end

local function treadmill(): Context.TreadmillService
	return h.ctx.Treadmill
end

-- The Humanoid of the current character of `player`.
local function humanoidOf(player: Player): Humanoid
	local character = assert(player.Character, "expected a character")
	return assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Treadmill edges", function()
	it("does not train a dead player", function()
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)

		humanoidOf(player).Health = 0
		expect(act(session, "TreadmillMount")).toEqual({ ok = false, code = "not_ready" })
		h.players:spawn(player, ON_TREADMILL, false)
		expect(act(session, "TreadmillMount")).toEqual({ ok = false, code = "not_ready" })
		ServerHarness.run(h, 3)

		expect(treadmill().isTraining(session)).toBe(false)
		expect(treadmill().speedOf(session)).toBe(0)
	end)

	it("gets a player off whose training tick throws", function()
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)
		act(session, "TreadmillMount")
		local before = Log.counter("Treadmill", "tick_failed")

		-- A level the treadmill has no row for, as a bug elsewhere would leave it.
		assert(session.profile, "expected a profile").rebirths = 99
		ServerHarness.step(h, 1)
		ServerHarness.step(h, SEND_SECONDS)

		expect(Log.counter("Treadmill", "tick_failed")).toBe(before + 1)
		expect(treadmill().isTraining(session)).toBe(false)
		expect(ServerHarness.lastState(h, player, "training")).toBeNil()
	end)
end)

describe("Treadmill edges of the walk", function()
	it("gives a respawned player their walking speed, not the belt's 0", function()
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)
		act(session, "TreadmillMount")
		ServerHarness.step(h, 1)
		expect(humanoidOf(player).WalkSpeed).toBe(0)

		h.players:spawn(player, ON_TREADMILL)

		local factor = MovementRules.walkFactor({
			speed = treadmill().speedOf(session),
			weight = 0,
			sprinting = false,
			restless = false,
		})
		expect(treadmill().isTraining(session)).toBe(false)
		expect(humanoidOf(player).WalkSpeed).toBeCloseTo(Config.BaseWalkSpeed * factor)
	end)

	it("walks again after dying on the treadmill", function()
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)
		act(session, "TreadmillMount")
		ServerHarness.step(h, 1)

		ServerHarness.die(h, player)
		h.players:spawn(player, ON_TREADMILL)
		expect(humanoidOf(player).WalkSpeed >= Config.BaseWalkSpeed).toBe(true)
		ServerHarness.run(h, 1)

		expect(humanoidOf(player).WalkSpeed >= Config.BaseWalkSpeed).toBe(true)
		expect(act(session, "TreadmillMount").ok).toBe(true)
	end)

	it("does nothing when a closed session stands up", function()
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)
		local walking = humanoidOf(player).WalkSpeed
		act(session, "TreadmillMount")

		-- What Persistence does when the store ends the profile session (decision D68).
		h.ctx.PlayerSession.markEnded(session)
		ServerHarness.step(h, ONE_CHECK)

		expect(humanoidOf(player).WalkSpeed).toBe(walking)
	end)
end)

describe("Treadmill edges of a failing tick", function()
	it("still ends the drinks when getting a failing player off throws", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		h.store:seed(PenSteps.keyOf(A), PenSteps.profile({ drinkUntil = h.wallNow() + 0.5 }))
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)
		act(session, "TreadmillMount")
		assert(session.profile, "expected a profile").rebirths = 99
		local sync = h.ctx.PlayerStateSync
		local set = sync.set
		-- Telling the client that the training ended throws, as a bug there would.
		jest.spyOn(sync, "set")
			.mockImplementation(function(on: Session, key: string, value: unknown)
				if key == "training" and value == nil then
					error("the state failed")
				end
				set(on, key, value)
			end)

		ServerHarness.step(h, 1)
		ServerHarness.step(h, SEND_SECONDS)

		expect(treadmill().isTraining(session)).toBe(false)
		expect(ServerHarness.lastState(h, player, "drinkUntil")).toBeNil()
	end)
end)
