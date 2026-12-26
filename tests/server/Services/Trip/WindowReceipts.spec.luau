--!strict
-- Tests for Trip, the escape window and what surrounds it: a receipt that comes late or after the
-- player left, what may not happen to the cargo meanwhile, and what is left for the next beast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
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
local B = 8000000002
local KEY = "SecondChance"

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	h.marketplace:sell(KEY)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A Second Chance that was saved", function()
	it("saves a receipt that comes late and uses it on the next escape", function()
		local player, session = PenSteps.seeded(h, A, {})
		local first, view = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		EscapeSteps.runTo(h, view, 31)
		expect(EscapeSteps.stateOf(h, first)).toBe("Loose")
		ShopSteps.receipt(h, session, KEY, "r1")
		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
		local windows = ServerHarness.stateCount(h, player, "escape")

		local second = CartSteps.capture(h, session, EscapeSteps.RARE)
		CartSteps.untilAwake(h, session, 1)

		expect(EscapeSteps.stateOf(h, second)).toBe("Carried")
		expect(CartSteps.bar(h, session, 1) > TripConfig.SecondChanceSleep - 2).toBe(true)
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
		ServerHarness.run(h, EscapeSteps.LONG_SECONDS)
		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		expect(EscapeSteps.stateOf(h, second)).toBe("Carried")
		expect(ServerHarness.stateCount(h, player, "escape")).toBe(windows)
		expect(ShopSteps.outcomes(h, player)).toEqual({
			"SecondChance saved",
			"SecondChance rescued",
		})
	end)

	it("is not spent on a plain Common", function()
		local _, session = PenSteps.seeded(h, A, { secondChances = 1 })

		local beastId = EscapeSteps.wake(h, session, EscapeSteps.COMMON)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
	end)
end)

describe("A receipt out of its time", function()
	it("lets go and saves the purchase of a player who leaves", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		h.players:leave(player)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")

		local _, again = ServerHarness.enter(h, A, CartSteps.MEADOW)
		expect(ShopSteps.receipt(h, again, KEY, "r1").granted).toBe(true)

		expect(ShopSteps.holdings(h, again).secondChances).toBe(1)
	end)

	it("does nothing when the prompt closes after the receipt saved the beast", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		ShopSteps.receipt(h, session, KEY, "r1")

		h.marketplace:closePrompt(player, KEY, true)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(CartSteps.bar(h, session, 1) <= TripConfig.SecondChanceSleep).toBe(true)
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
	end)
end)

-- Decision D109: nobody pays to learn how to play.
describe("A player who is still in the tutorial", function()
	it("is offered no Second Chance and spends none", function()
		local player, session =
			PenSteps.seeded(h, A, { tutorialStep = 5, speed = 150, secondChances = 1 })

		-- An Epic: the Rare of the sixth step is protected.
		local beastId = EscapeSteps.wake(h, session, "meadow_epic")

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(ServerHarness.stateCount(h, player, "escape")).toBe(0)
		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
	end)
end)

describe("The cargo while the window is open", function()
	it("takes no bump, Calm, delivery or capture", function()
		local player, session = PenSteps.seeded(h, A, {})
		local _, helper = PenSteps.seeded(h, B, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		CartSteps.teleport(h, helper, CartSteps.spotOf(A) + Vector3.new(3, 0, 0))
		local notices = #(h.notices[player] or {})

		h.ctx.Hazards.bump(session, "pothole")
		local own = ServerHarness.act(h, session, "CalmStart", {})
		local helped = ServerHarness.act(h, helper, "CalmStart", { targetUserId = A })
		local near = h.ctx.Beasts.spawn(EscapeSteps.COMMON, CartSteps.spotOf(A))
		local more = ServerHarness.act(h, session, "CaptureStart", { beastId = near })
		CartSteps.home(h, session)
		EscapeSteps.settle(h)

		expect(#(h.notices[player] or {})).toBe(notices)
		expect({ own, helped }).toEqual({
			{ ok = false, code = "not_available" },
			{ ok = false, code = "not_available" },
		})
		expect(more.ok).toBe(false)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(h.ctx.Pen.entriesOf(session)).toEqual({})
	end)

	it("lets go of the Calm that was on it, without spending", function()
		local player, session = PenSteps.seeded(h, A, {})
		CartSteps.capture(h, session, EscapeSteps.RARE)
		ServerHarness.run(h, (CartSteps.bar(h, session, 1) - 5) / CartSteps.rate(h, session, 1))
		local charges = h.ctx.Trip.calmChargesOf(session)
		expect(ServerHarness.act(h, session, "CalmStart", {}).ok).toBe(true)

		h.ctx.Hazards.bump(session, "pothole")
		EscapeSteps.settle(h)
		expect(EscapeSteps.view(h, player) ~= nil).toBe(true)
		expect(ServerHarness.lastState(h, player, "calm")).toBeNil()
		ServerHarness.run(h, 3)

		expect(CartSteps.bar(h, session, 1)).toBe(0)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(charges)
	end)
end)

-- Fails unless the bar of the next beast of `session` falls and its client shows no window.
local function expectNextFalls(player: Player, session: Session)
	EscapeSteps.settle(h)
	expect(EscapeSteps.view(h, player)).toBeNil()
	CartSteps.capture(h, session, EscapeSteps.RARE)
	ServerHarness.run(h, 5)
	expect(CartSteps.bar(h, session, 1) < 90).toBe(true)
end

describe("The end of a window", function()
	it("drops the cargo of a player who dies", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)

		ServerHarness.die(h, player)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.view(h, player)).toBeNil()
		ShopSteps.receipt(h, session, KEY, "r1")
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SecondChance saved" })
	end)

	it("lets the bar of the next beast fall after it closed by time", function()
		local player, session = PenSteps.seeded(h, A, {})
		local _, view = EscapeSteps.open(h, player, session)
		EscapeSteps.runTo(h, view, EscapeSteps.CLOSED_SECONDS)

		expectNextFalls(player, session)
	end)

	it("lets the bar of the next beast fall after a death", function()
		local player, session = PenSteps.seeded(h, A, {})
		EscapeSteps.open(h, player, session)
		ServerHarness.die(h, player)
		h.players:spawn(player)

		expectNextFalls(player, session)
	end)

	it("lets the bar of the next beast fall after a cancelled trip", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		h.ctx.Trip.cancel(session)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Gone")

		expectNextFalls(player, session)
	end)
end)
