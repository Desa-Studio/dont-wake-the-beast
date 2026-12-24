--!strict
-- Tests for Carts: the cart out of the pen, parked, carrying two beasts, its cage losing life while
-- one is awake, the Calm that stops it, the delivery zone that fills it and the break that leaves
-- the load loose (decision D77, scenario E15).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(script.Parent.CartSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Harness = ServerHarness.Harness
type Session = Context.Session

local A = 8000000001
local B = 8000000002
local DRAIN = 1.8 -- meadow_common
local DAMAGE = 5 -- meadow_common

local h: Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function act(session: Session, name: string, args: { [string]: any }?): Context.ActionResult
	-- Two seconds between two requests keep every action under its rate.
	h.clock:advance(2)
	return ServerHarness.act(h, session, name, args or {})
end

-- One beast captured, `seconds` later a second one: the first is the lower of the two.
local function twoBeasts(session: Session, seconds: number): (string, string)
	local first = CartSteps.capture(h, session)
	ServerHarness.run(h, seconds)
	return first, CartSteps.capture(h, session)
end

describe("Carts out and parked", function()
	it("takes the cart out when the session gets ready and gives it its two slots (E15)", function()
		local player, session = CartSteps.enter(h, A)

		local view = CartSteps.view(h, session)
		expect({ view.index, view.mode, view.slots, view.cageMax }).toEqual({ 1, "out", 2, 100 })
		expect(CartSteps.sent(h, player)).toEqual(view)
		expect(h.ctx.Carts.slotsOf(session)).toBe(2)
		twoBeasts(session, 0)
		local third =
			h.ctx.Beasts.spawn("meadow_common", CartSteps.spotOf(A) + Vector3.new(2, 0, 0))
		expect(act(session, "CaptureStart", { beastId = third })).toEqual({
			ok = false,
			code = "no_room",
		})
	end)

	it("parks and takes the cart out only on the own plot and with nothing loaded", function()
		local _, session = CartSteps.enter(h, A)

		expect(act(session, "CartPark")).toEqual({ ok = true, value = true })
		expect({ CartSteps.view(h, session).mode, h.ctx.Carts.slotsOf(session) }).toEqual({
			"parked",
			1,
		})
		expect(act(session, "CartPark")).toEqual({ ok = true, value = true })
		CartSteps.teleport(h, session, CartSteps.MEADOW)
		expect(act(session, "CartTakeOut")).toEqual({ ok = false, code = "too_far" })
		CartSteps.toPlot(h, session)
		expect(act(session, "CartTakeOut")).toEqual({ ok = true, value = true })
		expect(CartSteps.view(h, session).mode).toBe("out")
		CartSteps.capture(h, session)
		CartSteps.toPlot(h, session)
		expect(act(session, "CartPark")).toEqual({ ok = false, code = "carrying" })
		expect(CartSteps.view(h, session).mode).toBe("out")
	end)
end)

describe("Carts without a cart", function()
	it("refuses a player without a cart", function()
		local _, session = CartSteps.enter(h, A, { rebirths = 0 })

		expect(h.ctx.Carts.viewOf(session)).toBeNil()
		for _, name in { "CartTakeOut", "CartPark", "CartRepair" } do
			expect(act(session, name)).toEqual({ ok = false, code = "no_cart" })
		end
	end)

	it("counts half the weight of what the cart carries", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.capture(h, session, "meadow_epic")

		expect(h.ctx.Trip.loadOf(session).weight).toBe(35)
	end)
end)

describe("Carts cage", function()
	it(
		"loses cage health while a beast is awake and drains the others 50 % faster (E15)",
		function()
			local _, session = CartSteps.enter(h, A)
			twoBeasts(session, 30)
			CartSteps.untilAwake(h, session, 1)
			local cage = CartSteps.cage(h, session)
			ServerHarness.run(h, 2)

			expect(#h.ctx.Trip.cargoOf(session)).toBe(2)
			expect(CartSteps.view(h, session).cage.rate).toBe(DAMAGE)
			expect(CartSteps.cage(h, session)).toBeCloseTo(cage - 2 * DAMAGE)
			expect(CartSteps.rate(h, session, 2)).toBeCloseTo(DRAIN * 1.5)
		end
	)
end)

describe("Carts cage on its model", function()
	it("shows every client the cage the owner is told about, as it changes", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot({ world = true })
		local _, session = CartSteps.enter(h, A)
		local model = assert(CartSteps.body(h).Parent, "expected the cart")
		local function shown(): { unknown }
			return {
				model:GetAttribute("Cage"),
				model:GetAttribute("CageAt"),
				model:GetAttribute("CageRate"),
				model:GetAttribute("CageMax"),
			}
		end
		local function held(): { unknown }
			local view = CartSteps.view(h, session)
			return { view.cage.value, view.cage.at, view.cage.rate, view.cageMax }
		end
		expect(shown()).toEqual(held())

		CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)

		expect(CartSteps.view(h, session).cage.rate > 0).toBe(true)
		expect(shown()).toEqual(held())
	end)
end)

describe("Carts cage and what its model says", function()
	it("decides nothing by it: a cage emptied there alone breaks nothing", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot({ world = true })
		local _, session = CartSteps.enter(h, A)
		local model = assert(CartSteps.body(h).Parent, "expected the cart")

		for _, name in { "Cage", "CageAt", "CageMax" } do
			model:SetAttribute(name, 0)
		end
		model:SetAttribute("CageRate", 1000)
		ServerHarness.run(h, 1)

		local view = CartSteps.view(h, session)
		expect({ view.mode, CartSteps.cage(h, session) }).toEqual({ "out", 100 })
	end)
end)

describe("Carts cage and Calm", function()
	it("a Calm on the awake beast leaves it asleep at 35 and stops the cage (E15)", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)
		expect(act(session, "CalmStart").ok).toBe(true)
		ServerHarness.run(h, 2.2)
		local bar = CartSteps.bar(h, session, 1)
		ServerHarness.run(h, 0.2)
		local cage = CartSteps.cage(h, session)
		ServerHarness.run(h, 1)

		-- The Calm completed at one of the last two checks: at most 0.2 s of drain since.
		expect(bar >= 34 and bar <= 35).toBe(true)
		expect(CartSteps.view(h, session).cage.rate).toBe(0)
		expect(CartSteps.cage(h, session)).toBe(cage)
		expect(CartSteps.rate(h, session, 1)).toBeCloseTo(DRAIN)
	end)

	it("a Calm with two awake beasts raises one and the cage keeps losing for the other", function()
		local _, session = CartSteps.enter(h, A)
		twoBeasts(session, 0)
		CartSteps.untilAwake(h, session, 2)
		expect(CartSteps.view(h, session).cage.rate).toBe(2 * DAMAGE)
		expect(act(session, "CalmStart").ok).toBe(true)
		ServerHarness.run(h, 2.4)

		local bar = CartSteps.bar(h, session, 1)
		expect(CartSteps.view(h, session).cage.rate).toBe(DAMAGE)
		expect(bar >= 33 and bar <= 35).toBe(true)
		expect(CartSteps.rate(h, session, 1)).toBeCloseTo(DRAIN * 1.5)
		expect(CartSteps.bar(h, session, 2)).toBe(0)
	end)
end)

describe("Carts break", function()
	it("breaks the cart and drops everything loose when the cage runs out", function()
		local _, session = CartSteps.enter(h, A)
		local ended: { TripTypes.EndReason } = {}
		h.ctx.Trip.TripEnded:Connect(function(_session: Session, reason: TripTypes.EndReason)
			table.insert(ended, reason)
		end)
		local awake, asleep = twoBeasts(session, 50)
		CartSteps.untilAwake(h, session, 1)
		ServerHarness.run(h, CartSteps.cage(h, session) / DAMAGE + 0.2)

		local first, second = h.ctx.Beasts.get(awake), h.ctx.Beasts.get(asleep)
		expect({ first and first.state, first and first.awake }).toEqual({ "Loose", true })
		expect({ second and second.state, second and second.awake }).toEqual({ "Loose", false })
		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(assert(session.profile).cartBroken).toBe(true)
		expect(ended).toEqual({ "lost" })
		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
	end)
end)

describe("Carts cage at the delivery zone", function()
	it(
		"breaks a cart whose cage ran out before it reached the zone and fills one that arrives in time",
		function()
			local _, late = CartSteps.enter(h, A)
			local _, early = CartSteps.enter(h, B)
			local lateBeast = CartSteps.capture(h, late)
			local earlyBeast = CartSteps.capture(h, early)
			CartSteps.untilAwake(h, early, 1)
			h.clock:advance(CartRules.emptyAt(CartSteps.view(h, late).cage) - h.clock:now() + 0.05)
			CartSteps.home(h, late)
			CartSteps.home(h, early)

			local lost = h.ctx.Beasts.get(lateBeast)
			expect({ CartSteps.view(h, late).mode, lost and lost.state }).toEqual({
				"broken",
				"Loose",
			})
			local view = CartSteps.view(h, early)
			expect({ view.mode, view.cage.value }).toEqual({ "out", 100 })
			expect(h.ctx.Trip.cargoOf(early)).toEqual({ earlyBeast })
		end
	)

	it("fills the cage in the own delivery zone", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)
		ServerHarness.run(h, 2)
		expect(act(session, "CalmStart").ok).toBe(true)
		ServerHarness.run(h, 2.4)
		expect(CartSteps.cage(h, session) < 100).toBe(true)

		CartSteps.home(h, session)

		local view = CartSteps.view(h, session)
		expect({ view.cage.value, view.cage.rate, #h.ctx.Trip.cargoOf(session) }).toEqual({
			100,
			0,
			0,
		})
	end)
end)

describe("Carts belong to their owner", function()
	it("lets nobody else's action change a cage", function()
		local _, owner = CartSteps.enter(h, A)
		local _, other = CartSteps.enter(h, B)
		CartSteps.capture(h, other)
		CartSteps.untilAwake(h, other, 1)
		CartSteps.capture(h, owner)
		ServerHarness.run(h, 1)
		CartSteps.teleport(h, other, CartSteps.spotOf(A) + Vector3.new(3, 0, 0))
		expect(act(other, "CalmStart", { targetUserId = A }).ok).toBe(true)
		ServerHarness.run(h, 2.2)
		local beside =
			h.ctx.Beasts.spawn("meadow_common", CartSteps.spotOf(A) + Vector3.new(4, 0, 0))
		expect(act(other, "CaptureStart", { beastId = beside }).ok).toBe(true)
		expect(act(other, "CaptureFinish", { beastId = beside }).ok).toBe(true)
		ServerHarness.run(h, 1)

		local view = CartSteps.view(h, owner)
		expect({ view.cage.value, view.cage.rate }).toEqual({ 100, 0 })
		expect(CartSteps.view(h, other).cage.rate).toBe(DAMAGE)
	end)

	it("a trip the server cancels leaves the cart whole", function()
		local _, session = CartSteps.enter(h, A)
		twoBeasts(session, 0)

		h.ctx.Trip.cancel(session)
		ServerHarness.run(h, 0.4)

		local view = CartSteps.view(h, session)
		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
		expect({ view.mode, CartSteps.cage(h, session), view.cage.rate }).toEqual({ "out", 100, 0 })
	end)
end)
