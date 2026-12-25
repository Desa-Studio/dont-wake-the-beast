--!strict
-- Tests for Trip, the escape window and a Second Chance that comes free while it is open: a friend
-- who counts or a code. It is spent at once, as one saved before (decision D89).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(ReplicatedStorage.Tests.server.Services.Shop.ShopSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local FRIEND = 8000000002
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

describe("A Second Chance that comes with the window open", function()
	it("saves the beast at once, for the rest of the trip, and is spent", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)

		h.ctx.Shop.addSecondChances(session, 2)
		EscapeSteps.settle(h)

		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(CartSteps.bar(h, session, 1) > TripConfig.SecondChanceSleep - 2).toBe(true)
		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SecondChance rescued" })
		ServerHarness.run(h, EscapeSteps.LONG_SECONDS)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
	end)

	it("comes from a friend who brings their first beast home", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.referrers[FRIEND] = A
		local _, friend = PenSteps.seeded(h, FRIEND, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)

		CollectionSteps.deliver(h, friend, EscapeSteps.COMMON)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
	end)
end)

describe("What a Second Chance that comes with the window open saves", function()
	it("is a beast whose time ends at that same check", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)

		h.ctx.Shop.addSecondChances(session, 1)
		ServerHarness.step(h, TripConfig.EscapeWindowSeconds + 1)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
	end)

	it("is the cage of a cart, left at 50, with everything in it", function()
		local player, session = CartSteps.enter(h, A, { coins = 1e6 })
		EscapeSteps.load(h, session, EscapeSteps.RARE)
		EscapeSteps.emptyCage(h, session)
		expect(EscapeSteps.view(h, player) ~= nil).toBe(true)

		h.ctx.Shop.addSecondChances(session, 1)
		EscapeSteps.settle(h)
		ServerHarness.run(h, 6)

		expect(CartSteps.cage(h, session)).toBe(TripConfig.SecondChanceCage)
		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(h.ctx.Trip.countOf(session)).toBe(2)
	end)
end)

describe("A Second Chance that comes with the prompt of Roblox open", function()
	it("keeps the beast when the prompt closes without buying", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		h.ctx.Shop.addSecondChances(session, 1)
		EscapeSteps.settle(h)

		local answer =
			ServerHarness.act(h, session, "PromptClosed", { key = KEY, isPurchased = false })
		EscapeSteps.settle(h)

		expect(answer.ok).toBe(true)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
	end)

	it("keeps it too when the prompt closes before the next check", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)

		h.ctx.Shop.addSecondChances(session, 1)
		ServerHarness.act(h, session, "PromptClosed", { key = KEY, isPurchased = false })
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
	end)
end)

describe("A Second Chance that comes free and another that is paid", function()
	it("save the beast with the free one and keep the one paid afterwards", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		h.ctx.Shop.addSecondChances(session, 1)
		EscapeSteps.settle(h)

		local first = ShopSteps.receipt(h, session, KEY, "r1")
		ShopSteps.receipt(h, session, KEY, "r1")

		expect(first.granted).toBe(true)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
		expect(ShopSteps.outcomes(h, player)).toEqual({
			"SecondChance rescued",
			"SecondChance saved",
		})
	end)

	it("save the beast with the paid one when it came first, and keep the free one", function()
		local player, session = PenSteps.seeded(h, A, {})
		EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)

		ShopSteps.receipt(h, session, KEY, "r1")
		h.ctx.Shop.addSecondChances(session, 1)
		EscapeSteps.settle(h)

		expect(ShopSteps.holdings(h, session).secondChances).toBe(1)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SecondChance rescued" })
	end)
end)
