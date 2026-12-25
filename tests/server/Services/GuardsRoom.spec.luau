--!strict
-- Tests for Guards: no mother gets up behind who would lose a beast to her: what counts is the bar of each
-- beast they carry as it is now, and not a full one (spec 009, L-D08).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local Steps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local ME, FRIEND = 8000000001, 8000000002
local RARE = "meadow_rare"

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = Steps.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The player of `session` met a mother before and has `speed`.
local function train(session: Session, speed: number)
	h.ctx.Treadmill.addSpeed(session, speed)
	assert(session.profile, "expected a profile").metMom = true
end

-- Lets time pass until the first bar of `session` holds `value`.
local function waitFor(session: Session, value: number)
	local bar, rate = CartSteps.bar(h, session, 1), CartSteps.rate(h, session, 1)
	ServerHarness.run(h, (bar - value) / rate)
end

describe("Guards and a beast somebody left half awake", function()
	it("let who takes it up go home", function()
		local player, friend = ServerHarness.enter(h, FRIEND, Steps.MEADOW)
		-- Too slow for a mother.
		Steps.capture(h, friend, RARE)
		waitFor(friend, TripConfig.LooseSleep)
		local beastId = h.ctx.Trip.cargoOf(friend)[1]
		h.players:leave(player)
		local _, session = ServerHarness.enter(h, ME, Steps.MEADOW)
		train(session, Steps.TRAINED)

		local beast = assert(h.ctx.Beasts.get(beastId), "expected the beast")
		CartSteps.teleport(h, session, beast.position + Vector3.new(2, 2, 0))
		local args = { beastId = beastId }
		expect(ServerHarness.act(h, session, "CaptureStart", args).ok).toBe(true)
		-- A little more: the clock of the harness adds up tenths.
		h.clock:advance(TripConfig.LooseHoldSeconds + 0.1)
		expect(ServerHarness.act(h, session, "CaptureFinish", args).ok).toBe(true)

		expect(CartSteps.bar(h, session, 1)).toBeCloseTo(TripConfig.LooseSleep, 1)
		expect(#Steps.guards(h)).toBe(0)
	end)
end)

describe("Guards and a cart", function()
	-- A player who takes a Rare with another beast in the cart whose bar holds `value`.
	local function takeWith(value: number)
		local _, session = CartSteps.enter(h, ME)
		train(session, 9000)
		CartSteps.capture(h, session)
		waitFor(session, value)
		CartSteps.capture(h, session, RARE)
		expect(h.ctx.Trip.countOf(session)).toBe(2)
	end

	it("let who carries another beast that is waking up go home", function()
		takeWith(40)
		expect(#Steps.guards(h)).toBe(0)
	end)

	it("get up when both would get home asleep", function()
		takeWith(95)
		expect(#Steps.guards(h)).toBe(1)
		ServerHarness.step(h, Config.CheckSeconds)
	end)
end)
