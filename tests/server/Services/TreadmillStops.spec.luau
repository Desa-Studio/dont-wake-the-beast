--!strict
-- Tests for what ends a training on the treadmill (decision D71): a jump, getting off, loading a
-- beast, a death, a new character and leaving; each one credits what was gained until then and
-- nothing after (D26). Also the Speed added or reset by other services while the player trains.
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

type Harness = ServerHarness.Harness
type Session = Context.Session
-- One way a training ends, done to the player of `session`.
type Stop = { name: string, stop: (h: Harness, player: Player, session: Session) -> () }

local A = 8000000001
-- On the own treadmill of plot 1, the plot of the first player to enter, short of its centre.
local ON_TREADMILL = Vector3.new(-161, 3, 12)
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1

local STOPS: { Stop } = {
	{
		name = "a jump",
		stop = function(h, player)
			ServerHarness.jump(h, player)
		end,
	},
	{
		name = "getting off the treadmill",
		stop = function(h, player)
			ServerHarness.moveTo(h, player, Vector3.new(-161, 3, 35))
			ServerHarness.step(h, 1)
		end,
	},
	{
		name = "loading a beast",
		stop = function(h, _player, session)
			h.ctx.Trip.BeastLoaded:Fire(session, "b1")
		end,
	},
	{
		name = "a death",
		stop = function(h, player)
			ServerHarness.die(h, player)
		end,
	},
	{
		name = "a new character",
		stop = function(h, player)
			h.players:spawn(player, Vector3.new(-161, 3, 15))
		end,
	},
}

local h: Harness

local function act(session: Session, name: string): Context.ActionResult
	return ServerHarness.act(h, session, name, {})
end

local function treadmill(): Context.TreadmillService
	return h.ctx.Treadmill
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Treadmill stops", function()
	for _, case in STOPS do
		it(
			`stops training on {case.name}, keeps what was gained and gains nothing after`,
			function()
				local player, session = ServerHarness.enter(h, A, ON_TREADMILL)
				act(session, "TreadmillMount")
				ServerHarness.run(h, 2)

				case.stop(h, player, session)
				local gained = treadmill().speedOf(session)
				ServerHarness.run(h, 5)

				expect(treadmill().isTraining(session)).toBe(false)
				expect(gained).toBeGreaterThanOrEqual(9.99)
				expect(treadmill().speedOf(session)).toBe(gained)
				expect(ServerHarness.lastState(h, player, "training")).toBeNil()
			end
		)
	end

	it("keeps what was gained when the player leaves and gains nothing while away", function()
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)

		act(session, "TreadmillMount")
		ServerHarness.run(h, 5)
		h.players:leave(player)
		expect(PenSteps.saved(h, A).speed).toBeCloseTo(25)
		ServerHarness.run(h, 100)
		local back, again = ServerHarness.enter(h, A, ON_TREADMILL)
		ServerHarness.step(h, SEND_SECONDS)

		expect(treadmill().speedOf(again)).toBeCloseTo(25)
		expect(treadmill().isTraining(again)).toBe(false)
		expect(ServerHarness.lastState(h, back, "speed")).toBeCloseTo(25)
	end)
end)

describe("Treadmill once the profile session ended", function()
	it("stops the training of a session the store ended and writes no more Speed", function()
		local _, session = ServerHarness.enter(h, A, ON_TREADMILL)
		act(session, "TreadmillMount")
		ServerHarness.run(h, 2)

		-- What Persistence does when the store ends the profile session (decision D68).
		h.ctx.PlayerSession.markEnded(session)
		local before = treadmill().speedOf(session)
		ServerHarness.run(h, 5)

		expect(treadmill().isTraining(session)).toBe(false)
		expect(treadmill().speedOf(session)).toBe(before)
	end)
end)

describe("Treadmill Speed by other means", function()
	it("keeps Speed added by DevTools while training", function()
		local _, session = ServerHarness.enter(h, A, ON_TREADMILL)

		act(session, "TreadmillMount")
		ServerHarness.run(h, 2)
		treadmill().addSpeed(session, 100)
		ServerHarness.run(h, 2)
		act(session, "TreadmillDismount")

		expect(treadmill().speedOf(session)).toBeCloseTo(120)
	end)

	it("sets the Speed to 0 and stops training without crediting on a reset", function()
		h.store:seed(PenSteps.keyOf(A), PenSteps.profile({ speed = 300 }))
		local player, session = ServerHarness.enter(h, A, ON_TREADMILL)

		act(session, "TreadmillMount")
		ServerHarness.run(h, 2)
		treadmill().resetSpeed(session)
		ServerHarness.run(h, 2)

		expect(treadmill().isTraining(session)).toBe(false)
		expect(treadmill().speedOf(session)).toBe(0)
		expect(ServerHarness.lastState(h, player, "speed")).toBe(0)
	end)
end)
