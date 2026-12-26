--!strict
-- Tests for the contracts of the sprint 6 services (R001-T073): Shop, Vip, Tutorial and Analytics
-- boot in their place, and while nothing is for sale the game plays as before. What each one does
-- is tested by the tasks that fill them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 6001
-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ modules = HarnessModules.withDevTools(), devTools = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Sprint 6 services", function()
	it("boots with every module of sprint 6", function()
		local _, session = PenSteps.seeded(h, USER_ID, { speedStep = 2, tutorialStep = 3 })

		expect(h.ctx.Shop.name).toBe("Shop")
		expect(h.ctx.Vip.name).toBe("Vip")
		expect(h.ctx.Tutorial.name).toBe("Tutorial")
		expect(h.ctx.Analytics.name).toBe("Analytics")
		expect(h.ctx.Shop.speedStep(session)).toBe(2)
		expect(h.ctx.Tutorial.stepOf(session)).toBe(3)
		expect(h.analytics.sent).toEqual({})
		expect(h.chatTags).toEqual({})
	end)

	it("changes nothing while nothing is for sale", function()
		local _, session = PenSteps.seeded(h, USER_ID, {})
		local shop = h.ctx.Shop

		expect(shop.coinsFactor(session)).toBe(1)
		expect(shop.speedMultiplier(session)).toBe(1)
		expect(shop.isForSale("SpeedX2")).toBe(false)
		expect(shop.hasPass(session, "DoubleCoins")).toBe(false)
		expect((shop.takeSecondChance(session))).toBe(false)
		expect(shop.prompt(session, "SpeedX2")).toEqual({ ok = false, code = "coming_soon" })
		expect(h.marketplace.prompts).toEqual({})
	end)

	it("sells a Second Chance only through its own action", function()
		local _, session = PenSteps.seeded(h, USER_ID, {})

		local product = ServerHarness.act(h, session, "BuyProduct", { key = "SecondChance" })
		local pass = ServerHarness.act(h, session, "BuyPass", { key = "SpeedX2" })

		expect(product).toEqual({ ok = false, code = "bad_request" })
		expect(pass).toEqual({ ok = false, code = "bad_request" })
	end)
end)

describe("The players of the harness", function()
	it("are past the tutorial unless a spec says otherwise", function()
		local fresh = ServerHarness.enter(h, USER_ID, Vector3.new(0, 3, -200))
		local freshSession = assert(h.ctx.PlayerSession.get(fresh), "expected a session")
		local _, seeded = PenSteps.seeded(h, USER_ID + 1, {})
		local _, novice = PenSteps.seeded(h, USER_ID + 2, { tutorialStep = 0 })

		expect(h.ctx.Tutorial.stepOf(freshSession)).toBe(7)
		expect(h.ctx.Tutorial.stepOf(seeded)).toBe(7)
		expect(h.ctx.Tutorial.stepOf(novice)).toBe(0)
	end)
end)

describe("Trip without an escape window", function()
	it("lets a beast go at once as before", function()
		local _, session = PenSteps.seeded(h, USER_ID, {})
		local beastId = CartSteps.capture(h, session, "meadow_rare")
		CartSteps.untilAwake(h, session, 1)
		ServerHarness.step(h, CYCLE_SECONDS)

		local beast = assert(h.ctx.Beasts.get(beastId), "expected the beast")
		expect(beast.state).toBe("Loose")
		expect(h.ctx.Trip.countOf(session)).toBe(0)
	end)

	it("rescues nothing and has no Calm to refill", function()
		local _, session = PenSteps.seeded(h, USER_ID, {})
		CartSteps.capture(h, session, "meadow_rare")

		expect(h.ctx.Trip.rescue(session)).toBe(false)
		expect(h.ctx.Trip.refillCalm(session)).toBe(false)
	end)
end)

describe("Carts for the shop", function()
	it("says a cart is broken only while it is", function()
		local _, session = CartSteps.enter(h, USER_ID)
		local _, cartless = PenSteps.seeded(h, USER_ID + 1, {})
		expect(h.ctx.Carts.isBroken(session)).toBe(false)
		expect(h.ctx.Carts.isBroken(cartless)).toBe(false)

		CartSteps.breakCart(h, session)
		expect(h.ctx.Carts.isBroken(session)).toBe(true)

		expect(h.ctx.Carts.repair(session)).toBe(true)
		expect(h.ctx.Carts.isBroken(session)).toBe(false)
	end)

	it("sets the cage of a cart that is out, never above its maximum", function()
		local _, session = CartSteps.enter(h, USER_ID)

		h.ctx.Carts.setCage(session, TripConfig.SecondChanceCage)
		expect(CartSteps.cage(h, session)).toBe(TripConfig.SecondChanceCage)
		h.ctx.Carts.setCage(session, 1e6)
		expect(CartSteps.cage(h, session)).toBe(CartSteps.view(h, session).cageMax)

		CartSteps.breakCart(h, session)
		h.ctx.Carts.setCage(session, TripConfig.SecondChanceCage)
		expect(CartSteps.view(h, session).cage.value).toBe(0)
	end)
end)

describe("Persistence and DevTools for the shop", function()
	it("saves the profile when asked for a confirmed save", function()
		local player, session = PenSteps.seeded(h, USER_ID, {})
		local saves = assert(h.store:active(PenSteps.keyOf(USER_ID))).saves
		local function anything(): boolean
			return true
		end

		expect(h.ctx.Persistence.saveConfirmed(session, anything)).toBe(true)
		expect(assert(h.store:active(PenSteps.keyOf(USER_ID))).saves).toBe(saves + 1)
		h.players:leave(player)
		expect(h.ctx.Persistence.saveConfirmed(session, anything)).toBe(false)
	end)

	it("has no trial purchases yet", function()
		local player = PenSteps.seeded(h, USER_ID, {})

		expect(h.ctx.DevTools.nextPurchase(player)).toEqual({ ok = false, code = "disabled" })
	end)
end)
