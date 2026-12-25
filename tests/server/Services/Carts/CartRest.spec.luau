--!strict
-- Tests for a cart whose owner trains (spec 007, J2): it waits in its place while they are on the
-- treadmill and goes back to them once they walk away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(script.Parent.CartSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ world = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function act(session: Context.Session, name: string)
	assert(ServerHarness.act(h, session, name, {}).ok, `expected {name} to go through`)
end

local function train(session: Context.Session)
	local belt = CartSteps.plotOf(h, session).runner
	CartSteps.teleport(h, session, Vector3.new(belt.x, 3, belt.z))
	act(session, "TreadmillMount")
end

-- The player of `session` gets off, if they are on it, and walks out of the way.
local function leave(session: Context.Session)
	if h.ctx.Treadmill.isTraining(session) then
		act(session, "TreadmillDismount")
	end
	local belt = CartSteps.plotOf(h, session).treadmill
	CartSteps.teleport(h, session, Vector3.new(belt.x, 3, belt.z - 40))
	ServerHarness.run(h, 0.4)
end

local function mode(session: Context.Session): string
	return CartSteps.view(h, session).mode
end

describe("Carts while their owner trains", function()
	it("parks the cart that was out in its place, and brings it back after", function()
		local player, session = CartSteps.enter(h, A)
		expect(mode(session)).toBe("out")
		train(session)

		local spot = CartSteps.plotOf(h, session).cart
		local body = CartSteps.body(h)
		expect({ mode(session), body.Anchored }).toEqual({ "parked", true })
		expect(body.Position.X).toBeCloseTo(spot.x, 2)
		expect(body.Position.Z).toBeCloseTo(spot.z, 2)
		ServerHarness.step(h, 0.1)
		local sent = assert(CartSteps.sent(h, player), "expected the client to know")
		-- What they train for counts with the cart they leave with.
		expect({ sent.mode, sent.isResting }).toEqual({ "parked", true })

		-- Not while they are by the treadmill: it would come out on top of it.
		act(session, "TreadmillDismount")
		CartSteps.toPlot(h, session)
		ServerHarness.run(h, 1)
		expect(mode(session)).toBe("parked")

		leave(session)
		expect({ mode(session), CartSteps.body(h).Anchored }).toEqual({ "out", false })
		expect(CartSteps.view(h, session).isResting).toBe(false)
	end)
end)

describe("Carts that stay as they were while their owner trains", function()
	it("leaves parked the one that already was", function()
		local _, session = CartSteps.enter(h, A)
		act(session, "CartPark")
		train(session)
		leave(session)
		expect(mode(session)).toBe("parked")
	end)

	it("does nothing for a broken one", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.breakCart(h, session)
		train(session)
		leave(session)
		expect(mode(session)).toBe("broken")
	end)

	it("gives the cart back to who takes it out again after training twice", function()
		local _, session = CartSteps.enter(h, A)
		for _ = 1, 2 do
			train(session)
			expect(mode(session)).toBe("parked")
			leave(session)
			expect(mode(session)).toBe("out")
		end
	end)
end)

describe("Carts that wait for their owner by the treadmill", function()
	-- A player whose cart waits, off the belt and still beside it.
	local function resting(): Context.Session
		local _, session = CartSteps.enter(h, A)
		train(session)
		act(session, "TreadmillDismount")
		CartSteps.toPlot(h, session)
		return session
	end

	it("brings back the new one after a rebirth", function()
		local session = resting()
		h.ctx.Rebirth.grant(session)
		expect(mode(session)).toBe("parked")
		leave(session)
		expect(mode(session)).toBe("out")
	end)

	it("leaves parked the one its owner parks", function()
		local session = resting()
		act(session, "CartPark")
		expect(CartSteps.view(h, session).isResting).toBe(false)
		leave(session)
		expect(mode(session)).toBe("parked")
	end)

	it("does not come to an owner with a beast in their arms", function()
		local session = resting()
		CartSteps.capture(h, session)
		ServerHarness.run(h, 0.4)
		expect({ mode(session), h.ctx.Trip.countOf(session) }).toEqual({ "parked", 1 })
	end)
end)
