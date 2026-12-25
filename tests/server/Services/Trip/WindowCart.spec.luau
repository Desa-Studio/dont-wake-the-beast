--!strict
-- Tests for Trip and Carts, the escape window with the cart out (decision D89): a cage at 0 waits
-- for the player, a Second Chance leaves cage and beasts at 50, and without one the cart breaks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local ShopSteps = require(ReplicatedStorage.Tests.server.Services.Shop.ShopSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local KEY = "SecondChance"

local h: ServerHarness.Harness
-- What got away and how each trip ended, in one list, in order.
local heard: { string }

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	h.marketplace:sell(KEY)
	heard = {}
	h.ctx.Trip.BeastEscaped:Connect(function(_session: Session, beastId: string)
		table.insert(heard, beastId)
	end)
	h.ctx.Trip.TripEnded:Connect(function(_session: Session, reason: string)
		table.insert(heard, reason)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- A player whose cart holds an awake Rare and a sleeping Common, with its cage at 0 and the
-- window open. Returns the player, the session and both ids.
local function openCart(): (Player, Session, string, string)
	local player, session = CartSteps.enter(h, A, { coins = 1e6 })
	local awake, asleep = EscapeSteps.load(h, session, EscapeSteps.RARE)
	EscapeSteps.emptyCage(h, session)
	assert(EscapeSteps.view(h, player), "expected an escape window")
	return player, session, awake, asleep
end

describe("The escape window with the cart out", function()
	it("holds a cage at 0 while the window is open", function()
		local _, session, awake, asleep = openCart()
		local bar = CartSteps.bar(h, session, 2)

		ServerHarness.run(h, 4)
		h.ctx.Hazards.bump(session, "ram")

		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(CartSteps.cage(h, session)).toBe(0)
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ awake, asleep })
		expect(CartSteps.bar(h, session, 2)).toBe(bar)
	end)

	it("leaves the cage at 50 and every beast asleep", function()
		local _, session = openCart()
		local bar = CartSteps.bar(h, session, 2)
		expect(bar > TripConfig.SecondChanceSleep).toBe(true)

		ShopSteps.receipt(h, session, KEY, "r1")

		expect(CartSteps.cage(h, session)).toBe(TripConfig.SecondChanceCage)
		expect(CartSteps.bar(h, session, 1)).toBeCloseTo(TripConfig.SecondChanceSleep)
		expect(CartSteps.bar(h, session, 2)).toBeCloseTo(bar)
		ServerHarness.run(h, 2)
		expect(CartSteps.cage(h, session)).toBe(TripConfig.SecondChanceCage)
		expect(CartSteps.view(h, session).mode).toBe("out")
		-- With nothing awake the bars fall at the pace of their species again.
		expect(CartSteps.rate(h, session, 2)).toBeCloseTo(1.8)
	end)
end)

describe("The end of the window with the cart out", function()
	it("spends a saved one at once", function()
		local player, session = CartSteps.enter(h, A, { secondChances = 1 })
		EscapeSteps.load(h, session, EscapeSteps.RARE)

		EscapeSteps.emptyCage(h, session)

		expect(CartSteps.cage(h, session)).toBe(TripConfig.SecondChanceCage)
		expect(h.ctx.Trip.countOf(session)).toBe(2)
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
	end)

	it("breaks the cart when the window closes", function()
		local player, session, awake, asleep = openCart()

		ServerHarness.run(h, EscapeSteps.CLOSED_SECONDS)

		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(EscapeSteps.stateOf(h, awake)).toBe("Loose")
		expect(EscapeSteps.stateOf(h, asleep)).toBe("Loose")
		expect(heard).toEqual({ awake, "lost" })
		expect(EscapeSteps.view(h, player)).toBeNil()
	end)

	it("leaves the cart whole when the trip is cancelled", function()
		local _, session = openCart()

		h.ctx.Trip.cancel(session)
		EscapeSteps.settle(h)
		EscapeSteps.settle(h)

		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(CartSteps.cage(h, session)).toBe(TripConfig.SecondChanceCage)
		expect(heard).toEqual({ "cancelled" })
	end)
end)

describe("The cage while the window is open", function()
	it("does not fill on the own zone, and nothing is delivered there", function()
		local _, session, awake, asleep = openCart()

		CartSteps.home(h, session)
		ServerHarness.run(h, 1)

		expect(CartSteps.cage(h, session)).toBe(0)
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ awake, asleep })
	end)

	it("does not fill with a level of the Cage upgrade", function()
		local _, session = openCart()

		expect(ServerHarness.act(h, session, "BuyUpgrade", { name = "Cage" }).ok).toBe(true)
		expect(CartSteps.cage(h, session)).toBe(0)
		ServerHarness.run(h, EscapeSteps.CLOSED_SECONDS)

		expect(CartSteps.view(h, session).mode).toBe("broken")
	end)
end)

describe("The cargo of a cart with the window open", function()
	it("takes no capture even with a free slot", function()
		local player, session = CartSteps.enter(h, A)
		CartSteps.capture(h, session, EscapeSteps.RARE)
		CartSteps.untilAwake(h, session, 1)
		EscapeSteps.emptyCage(h, session)
		expect(EscapeSteps.view(h, player) ~= nil).toBe(true)
		expect(h.ctx.Carts.slotsOf(session) - h.ctx.Trip.countOf(session)).toBe(1)
		local near = { beastId = h.ctx.Beasts.spawn(EscapeSteps.COMMON, CartSteps.spotOf(A)) }

		expect(ServerHarness.act(h, session, "CaptureStart", near).ok).toBe(false)

		ShopSteps.receipt(h, session, KEY, "r1")
		h.clock:advance(1)
		expect(ServerHarness.act(h, session, "CaptureStart", near).ok).toBe(true)
	end)

	it("is lost when the player dies", function()
		local player, _, awake, asleep = openCart()

		ServerHarness.die(h, player)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, awake)).toBe("Loose")
		expect(EscapeSteps.stateOf(h, asleep)).toBe("Loose")
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(heard).toEqual({ "lost" })
	end)

	it("is lost when the player leaves, and the purchase is saved", function()
		local player, session, awake, asleep = openCart()
		EscapeSteps.ask(h, session)

		h.players:leave(player)

		expect(EscapeSteps.stateOf(h, awake)).toBe("Loose")
		expect(EscapeSteps.stateOf(h, asleep)).toBe("Loose")
		expect(heard).toEqual({ "lost" })
		local _, again = ServerHarness.enter(h, A, CartSteps.MEADOW)
		ShopSteps.receipt(h, again, KEY, "r1")
		expect(ShopSteps.holdings(h, again).secondChances).toBe(1)
	end)
end)

-- What the review of R001-T080 found: these counted as lost and never as escaped.
describe("The beasts that were awake in a cart", function()
	it("escape when it breaks, and the ones asleep do not", function()
		local _, session = CartSteps.enter(h, A)
		local awake = EscapeSteps.load(h, session, EscapeSteps.COMMON)

		EscapeSteps.emptyCage(h, session)

		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(heard).toEqual({ awake, "lost" })
	end)

	it("escape once each when two were awake", function()
		local _, session = CartSteps.enter(h, A, { rebirths = 4 })
		local first = CartSteps.capture(h, session, EscapeSteps.COMMON)
		local second = CartSteps.capture(h, session, EscapeSteps.COMMON)
		CartSteps.untilAwake(h, session, 1)
		CartSteps.untilAwake(h, session, 2)

		EscapeSteps.emptyCage(h, session)

		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(heard).toEqual({ first, second, "lost" })
	end)

	it("do not count as escaped when their player dies", function()
		local player, session = CartSteps.enter(h, A)
		EscapeSteps.load(h, session, EscapeSteps.COMMON)

		ServerHarness.die(h, player)

		expect(heard).toEqual({ "lost" })
	end)
end)
