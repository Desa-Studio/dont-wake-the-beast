--!strict
-- Tests for Trip with the cart out: what rides in it goes into the pen together, an awake beast
-- waits in it until it is calmed, Suspension softens the bumps, and every beast shows its slot
-- (decision D77; the multiple delivery of sprint 2).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Harness = ServerHarness.Harness
type Session = Context.Session

local A = 8000000001
local COMMON = "meadow_common"

local h: Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The levels of a profile with no upgrade but those of `fields`.
local function levels(fields: { [string]: number }): { [string]: number }
	local all: { [string]: number } = {}
	for _, name in Economy.UpgradeNames do
		all[name] = fields[name] or 0
	end
	return all
end

-- What a pothole takes from the first bar of `session` now.
local function potholeLoss(session: Session): number
	local before = CartSteps.bar(h, session, 1)
	h.ctx.Hazards.bump(session, "pothole")
	return before - CartSteps.bar(h, session, 1)
end

describe("Trip with the cart out", function()
	it("delivers both sleeping beasts of the cart at once", function()
		local _, session = CartSteps.enter(h, A)
		local delivered: { string } = {}
		local ended: { TripTypes.EndReason } = {}
		h.ctx.Trip.BeastDelivered:Connect(function(_session: Session, beastId: string)
			table.insert(delivered, beastId)
		end)
		h.ctx.Trip.TripEnded:Connect(function(_session: Session, reason: TripTypes.EndReason)
			table.insert(ended, reason)
		end)
		local first = CartSteps.capture(h, session)
		local second = CartSteps.capture(h, session)

		CartSteps.home(h, session)

		expect(delivered).toEqual({ first, second })
		expect(ended).toEqual({ "delivered" })
		expect(#h.ctx.Pen.entriesOf(session)).toBe(2)
		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
	end)

	it("keeps an awake beast in the cart until it is calmed", function()
		local player, session = CartSteps.enter(h, A)
		local awake = CartSteps.capture(h, session)
		ServerHarness.run(h, 30)
		CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)

		CartSteps.home(h, session)
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ awake })
		expect(ServerHarness.lastState(h, player, "fullPen")).toBeNil()
		ServerHarness.run(h, 1)
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ awake })
		expect(ServerHarness.act(h, session, "CalmStart", {}).ok).toBe(true)
		ServerHarness.run(h, 2.4)

		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
		expect(#h.ctx.Pen.entriesOf(session)).toBe(2)
	end)
end)

describe("Trip with the cart out at a full pen", function()
	it("offers the sleeping beast for the full pen, never the awake one", function()
		local player, session = CartSteps.enter(h, A, { beasts = PenSteps.beasts(10, COMMON) })
		local awake = CartSteps.capture(h, session)
		ServerHarness.run(h, 30)
		CartSteps.capture(h, session)
		CartSteps.untilAwake(h, session, 1)
		CartSteps.home(h, session)

		expect(ServerHarness.lastState(h, player, "fullPen")).toEqual({ species = COMMON })
		local sold =
			ServerHarness.act(h, session, "ResolveFullPen", { index = 0, species = COMMON })

		expect(sold.ok).toBe(true)
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ awake })
	end)

	it("delivers nothing from a cart whose cage is spent", function()
		local _, session = CartSteps.enter(h, A)
		local beastId = CartSteps.capture(h, session)
		local view = CartSteps.view(h, session)
		local spent: CartTypes.CartView = {
			index = view.index,
			slots = view.slots,
			mode = view.mode,
			cage = CartRules.cageStart(0, h.clock:now(), 0),
			cageMax = view.cageMax,
			isResting = false,
		}
		-- Carts breaks the cart on its own check; Trip must not deliver from it meanwhile.
		jest.spyOn(h.ctx.Carts, "viewOf").mockReturnValue(spent)

		CartSteps.home(h, session)

		expect(h.ctx.Trip.cargoOf(session)).toEqual({ beastId })
	end)
end)

describe("Trip with the cart out and Suspension", function()
	it("takes 10 % less per Suspension level only with the cart out", function()
		local _, session = CartSteps.enter(h, A, { upgrades = levels({ Suspension = 2 }) })
		CartSteps.capture(h, session)
		expect(potholeLoss(session)).toBeCloseTo(6.4)
		CartSteps.home(h, session)
		h.clock:advance(2)
		expect(ServerHarness.act(h, session, "CartPark", {}).ok).toBe(true)

		CartSteps.capture(h, session)

		expect(potholeLoss(session)).toBeCloseTo(8)
	end)
end)

describe("Trip with the cart out and its slots", function()
	it("writes the cart slot of each beast and moves them up when one leaves", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot({ world = true })
		local _, session = CartSteps.enter(h, A, { beasts = PenSteps.beasts(9, COMMON) })
		local first = CartSteps.capture(h, session)
		local second = CartSteps.capture(h, session)
		local function slotOf(beastId: string): unknown
			local model = assert(h.root:FindFirstChild(beastId, true), "expected the beast's model")
			return model:GetAttribute("CartSlot")
		end
		expect({ slotOf(first), slotOf(second) }).toEqual({ 1, 2 })

		CartSteps.home(h, session)

		expect(h.ctx.Trip.cargoOf(session)).toEqual({ second })
		expect(slotOf(second)).toBe(1)
	end)
end)

describe("A cart with a beast the pen breaks on", function()
	it("delivers the others once, tells of them and keeps that one", function()
		local _, session = CartSteps.enter(h, A)
		local first, second = CartSteps.capture(h, session), CartSteps.capture(h, session)
		local admit, asked = h.ctx.Pen.admit, 0
		jest.spyOn(h.ctx.Pen, "admit").mockImplementation(function(of, entry)
			asked += 1
			assert(asked % 2 == 1, "a pen that breaks")
			return admit(of, entry)
		end)
		local told = {}
		h.ctx.Trip.BeastDelivered:Connect(function(_, beastId)
			table.insert(told, beastId)
		end)

		CartSteps.home(h, session)

		expect(told).toEqual({ first })
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ second })
		expect(h.ctx.Pen.countOf(session)).toBe(1)
	end)
end)
