--!strict
-- Tests for Trip, the escape window of a beast in the arms (E18, decision D89): it opens for
-- something valuable while a Second Chance is for sale, and ends saved, by time or by the player.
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

local function refusal(code: string): Context.ActionResult
	return { ok = false, code = code }
end

-- A second player stands next to the player `userId` of the specs.
local function neighbor(userId: number): Session
	local _, session = PenSteps.seeded(h, B, {})
	CartSteps.teleport(h, session, CartSteps.spotOf(userId) + Vector3.new(3, 0, 0))
	return session
end

describe("The escape window", function()
	it("offers Second Chance and keeps the beast (E18)", function()
		local player, session = PenSteps.seeded(h, A, {})
		local other = neighbor(A)
		local beastId, view = EscapeSteps.open(h, player, session)

		expect(view.endsAt).toBeCloseTo(view.openedAt + TripConfig.EscapeWindowSeconds)
		expect(view.requested).toBe(false)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(h.ctx.Trip.cargoOf(session)).toEqual({ beastId })
		local taken = ServerHarness.act(h, other, "CaptureStart", { beastId = beastId })
		expect(taken.ok).toBe(false)
	end)

	it("puts the beast back to sleep at 50 (E18)", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId, view = EscapeSteps.open(h, player, session)
		expect(EscapeSteps.ask(h, session).ok).toBe(true)
		EscapeSteps.runTo(h, view, 3)

		expect(ShopSteps.receipt(h, session, KEY, "r1").granted).toBe(true)

		expect(CartSteps.bar(h, session, 1)).toBeCloseTo(TripConfig.SecondChanceSleep)
		EscapeSteps.settle(h)
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(CartSteps.rate(h, session, 1) > 0).toBe(true)
		expect(ShopSteps.holdings(h, session).secondChances).toBe(0)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SecondChance rescued" })
	end)
end)

describe("What opens a window", function()
	it("opens once in a trip, and again in the next one", function()
		local player, session = PenSteps.seeded(h, A, {})
		EscapeSteps.open(h, player, session)
		ShopSteps.receipt(h, session, KEY, "r1")
		ServerHarness.run(h, EscapeSteps.LONG_SECONDS)
		expect(EscapeSteps.view(h, player)).toBeNil()

		CartSteps.home(h, session)

		expect(#h.ctx.Pen.entriesOf(session)).toBe(1)
		EscapeSteps.open(h, player, session)
	end)

	it("opens for a mutated Common", function()
		local player, session = PenSteps.seeded(h, A, {})

		local beastId = EscapeSteps.wake(h, session, EscapeSteps.COMMON, "Golden")

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(EscapeSteps.view(h, player) ~= nil).toBe(true)
	end)

	it("lets go at once when nothing is for sale", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot()
		local player, session = PenSteps.seeded(h, A, {})

		local beastId = EscapeSteps.wake(h, session, EscapeSteps.RARE)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.view(h, player)).toBeNil()
	end)

	it("lets a plain Common go at once", function()
		local player, session = PenSteps.seeded(h, A, {})

		local beastId = EscapeSteps.wake(h, session, EscapeSteps.COMMON)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(ServerHarness.stateCount(h, player, "escape")).toBe(0)
	end)
end)

describe("The time of the window", function()
	it("lets go at 10 s without a request", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId, view = EscapeSteps.open(h, player, session)
		EscapeSteps.runTo(h, view, 9.8)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")

		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(h.ctx.Trip.countOf(session)).toBe(0)
	end)

	it("waits up to 30 s once asked", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId, view = EscapeSteps.open(h, player, session)
		expect(EscapeSteps.ask(h, session).ok).toBe(true)
		EscapeSteps.runTo(h, view, 29.8)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(EscapeSteps.view(h, player)).toEqual({
			openedAt = view.openedAt,
			endsAt = view.openedAt + TripConfig.EscapeWindowMaxSeconds,
			requested = true,
		})

		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)
end)

describe("Saying no to a Second Chance", function()
	local function decline(session: Session): Context.ActionResult
		return ServerHarness.act(h, session, "SecondChanceDecline", {})
	end

	it("lets go at once, with nobody waiting for the time to pass", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)

		expect(decline(session).ok).toBe(true)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.view(h, player)).toBeNil()
	end)

	it("does not take back what is being paid", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)

		expect(decline(session)).toEqual(refusal("busy"))
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
	end)

	it("keeps the beast when a free one came just before", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		h.ctx.Shop.addSecondChances(session, 1)

		expect(decline(session).ok).toBe(true)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
	end)
end)

describe("The prompt of the window", function()
	it("lets go as soon as the prompt is cancelled", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)

		h.marketplace:closePrompt(player, KEY, false)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)

	it("goes on when the prompt of an earlier window closes", function()
		local player, session = PenSteps.seeded(h, A, {})
		local first, view = EscapeSteps.open(h, player, session)
		expect(EscapeSteps.ask(h, session).ok).toBe(true)
		EscapeSteps.runTo(h, view, 30.4)
		expect(EscapeSteps.stateOf(h, first)).toBe("Loose")
		local second = EscapeSteps.open(h, player, session)

		h.marketplace:closePrompt(player, KEY, false)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, second)).toBe("Carried")
	end)

	it("answers no_window to a press that comes late", function()
		local player, session = PenSteps.seeded(h, A, {})
		local _, view = EscapeSteps.open(h, player, session)
		EscapeSteps.runTo(h, view, EscapeSteps.CLOSED_SECONDS)

		expect(EscapeSteps.ask(h, session)).toEqual(refusal("no_window"))
		expect(h.marketplace.prompts).toEqual({})
	end)

	it("keeps waiting for the receipt when the prompt closes with a purchase", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		h.marketplace:closePrompt(player, KEY, true)
		ServerHarness.run(h, 10)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")

		ShopSteps.receipt(h, session, KEY, "r1")

		expect(CartSteps.bar(h, session, 1)).toBeCloseTo(TripConfig.SecondChanceSleep)
	end)
end)

describe("Asking for a Second Chance", function()
	it("needs a window that is open", function()
		local _, session = PenSteps.seeded(h, A, {})
		CartSteps.capture(h, session, EscapeSteps.RARE)

		expect(EscapeSteps.ask(h, session)).toEqual(refusal("no_window"))
		expect(h.marketplace.prompts).toEqual({})
	end)

	it("opens one prompt and does not lengthen the window when it cannot", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.marketplace:sell("CoinsSmall")
		CartSteps.capture(h, session, EscapeSteps.RARE)
		CartSteps.untilAwake(h, session, 1)
		EscapeSteps.settle(h)
		ShopSteps.buy(h, session, "CoinsSmall")

		expect(EscapeSteps.ask(h, session)).toEqual(refusal("busy"))
		EscapeSteps.settle(h)
		expect(assert(EscapeSteps.view(h, player), "expected a window").requested).toBe(false)

		h.marketplace:closePrompt(player, "CoinsSmall", false)
		expect(EscapeSteps.ask(h, session).ok).toBe(true)
		expect(EscapeSteps.ask(h, session)).toEqual(refusal("busy"))
		expect(#h.marketplace.prompts).toBe(2)
	end)
end)
