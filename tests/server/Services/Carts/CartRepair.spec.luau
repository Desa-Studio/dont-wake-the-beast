--!strict
-- Tests for Carts: a broken cart that comes back 20 s after its owner reaches the plot or at once
-- for coins, a broken cart that is saved, and the cart that changes with a rebirth or the Cage
-- upgrade (decisions D77 and D79).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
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
local PRICE = 7500
local RESPAWN = 20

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

describe("Carts repair", function()
	it("brings a broken cart back 20 s after its owner reaches the plot", function()
		local player, session = CartSteps.enter(h, A)
		CartSteps.breakCart(h, session)
		ServerHarness.run(h, 30)
		expect(CartSteps.view(h, session).repairAt).toBeNil()

		CartSteps.toPlot(h, session)
		ServerHarness.run(h, 0.2)
		local arrived = h.clock:now()
		expect(CartSteps.view(h, session).repairAt).toBeCloseTo(arrived + RESPAWN)
		ServerHarness.run(h, RESPAWN - 0.4)
		expect(CartSteps.view(h, session).mode).toBe("broken")
		ServerHarness.run(h, 0.6)

		local view = CartSteps.view(h, session)
		expect({ view.mode, view.cage.value, view.repairAt }).toEqual({ "out", 100, nil })
		expect(CartSteps.sent(h, player)).toEqual(view)
		expect(assert(session.profile).cartBroken).toBe(false)
	end)
end)

describe("Carts repair for coins", function()
	it("repairs at once for its price, only on the plot", function()
		local _, session = CartSteps.enter(h, A, { coins = PRICE })
		local _, poor = CartSteps.enter(h, B, { coins = PRICE - 1 })
		local reasons: { string } = {}
		h.ctx.Wallet.CoinsChanged:Connect(
			function(_session: Session, delta: number, reason: Economy.CoinReason)
				table.insert(reasons, `{reason} {delta}`)
			end
		)
		expect(act(session, "CartRepair")).toEqual({ ok = false, code = "not_broken" })
		CartSteps.breakCart(h, session)
		CartSteps.breakCart(h, poor)
		expect(act(session, "CartRepair")).toEqual({ ok = false, code = "too_far" })
		CartSteps.toPlot(h, poor)
		expect(act(poor, "CartRepair")).toEqual({ ok = false, code = "no_coins" })
		CartSteps.toPlot(h, session)

		local first, again = PenSteps.dispatchTwice(h, session, "CartRepair", {})

		expect({ first.ok, again.ok }).toEqual({ true, true })
		expect(act(session, "CartRepair")).toEqual({ ok = false, code = "not_broken" })
		expect(reasons).toEqual({ `repair {-PRICE}` })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(CartSteps.view(h, poor).mode).toBe("broken")
	end)
end)

describe("Carts saved broken", function()
	it("comes back broken to a player who left with it broken", function()
		local player, session = CartSteps.enter(h, A)
		CartSteps.breakCart(h, session)
		h.players:leave(player)
		expect(PenSteps.saved(h, A).cartBroken).toBe(true)
		ServerHarness.run(h, 60)

		local _, back = ServerHarness.enter(h, A, CartSteps.MEADOW)

		local view = CartSteps.view(h, back)
		expect({ view.mode, view.repairAt }).toEqual({ "broken", h.clock:now() + RESPAWN })
	end)
end)

describe("Carts change with the player", function()
	it("rebuilds the cart of the new row after a rebirth", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot({ world = true })
		local _, session = CartSteps.enter(h, A)

		h.ctx.Rebirth.grant(session)
		h.ctx.Rebirth.grant(session)

		local view = CartSteps.view(h, session)
		expect({ view.index, view.slots, view.cageMax, view.mode }).toEqual({ 2, 3, 150, "out" })
		expect(CartSteps.cage(h, session)).toBe(150)
		local models = assert(h.root:FindFirstChild("Carts"), "expected the carts"):GetChildren()
		expect(#models).toBe(1)
		expect({ models[1]:GetAttribute("Index"), models[1]:GetAttribute("Mode") }).toEqual({
			2,
			"out",
		})
	end)

	it("gives the fifth cart six slots and 300 cage on rebirth 10", function()
		local _, session = CartSteps.enter(h, A, { rebirths = 9 })
		local before = CartSteps.view(h, session)
		expect({ before.index, before.slots, before.cageMax }).toEqual({ 4, 5, 250 })

		h.ctx.Rebirth.grant(session)

		local view = CartSteps.view(h, session)
		expect({ view.index, view.slots, view.cageMax, view.mode }).toEqual({ 5, 6, 300, "out" })
		expect(CartSteps.cage(h, session)).toBe(300)
	end)

	it("raises the cage maximum when Cage is bought", function()
		local _, session = CartSteps.enter(h, A, { coins = 2000 })

		expect(act(session, "BuyUpgrade", { name = "Cage" })).toEqual({ ok = true, value = 1 })

		local view = CartSteps.view(h, session)
		expect({ view.cageMax, CartSteps.cage(h, session) }).toEqual({ 125, 125 })
	end)
end)
