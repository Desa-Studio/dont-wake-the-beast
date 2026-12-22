--!strict
-- Tests for Carts at its edges: the cage decided on the frame the cart reaches the zone, a death
-- with an awake beast in the cart and a cancelled trip that leaves no damage behind (decision D77).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(script.Parent.CartSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
-- One frame of the harness, shorter than CheckSeconds.
local FRAME_SECONDS = 1 / 60

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Carts at the zone", function()
	it("fills the cage on the first frame the cart is in the own zone", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)
		local left = CartRules.emptyAt(CartSteps.view(h, session).cage) - h.clock:now()
		ServerHarness.run(h, left - 0.1)

		local center = CartSteps.plotOf(h, session).delivery.center
		CartSteps.teleport(h, session, Vector3.new(center.x, 3, center.z))
		ServerHarness.step(h, FRAME_SECONDS)
		ServerHarness.step(h, 0.2)

		local view = CartSteps.view(h, session)
		expect({ view.mode, #h.ctx.Trip.cargoOf(session) }).toEqual({ "out", 1 })
	end)
end)

describe("Carts and the end of a trip", function()
	it("a death lets the awake beast of the cart run and stops the cage", function()
		local player, session = CartSteps.enter(h, A)
		local beastId = CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)

		ServerHarness.die(h, player)
		ServerHarness.run(h, 0.4)

		local beast = h.ctx.Beasts.get(beastId)
		local view = CartSteps.view(h, session)
		expect({ beast and beast.state, beast and beast.awake }).toEqual({ "Loose", true })
		expect({ view.mode, view.cage.rate }).toEqual({ "out", 0 })
	end)

	it("two awake beasts of a broken cart land apart", function()
		local player, session = CartSteps.enter(h, A)
		local first, second = CartSteps.capture(h, session), CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)
		CartSteps.untilAwake(h, session, 2)
		ServerHarness.die(h, player)

		local one, other = h.ctx.Beasts.get(first), h.ctx.Beasts.get(second)
		assert(one and other, "expected both beasts")
		expect({ one.awake, other.awake }).toEqual({ true, true })
		expect((one.position - other.position).Magnitude > 5).toBe(true)
	end)

	it("a cancelled trip with an awake beast leaves no damage on the cart it parks", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)
		CartSteps.toPlot(h, session)

		h.ctx.Trip.cancel(session)
		expect(ServerHarness.act(h, session, "CartPark", {}).ok).toBe(true)

		local view = CartSteps.view(h, session)
		expect({ view.mode, view.cage.rate }).toEqual({ "parked", 0 })
	end)
end)
