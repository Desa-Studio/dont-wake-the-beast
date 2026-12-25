--!strict
-- Tests for Trip, what a Second Chance is worth (decision D114): the beasts it saved do not wake up
-- again in that trip, and one that nobody paid for is let go where its window opened.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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

-- Pays for the Second Chance of the window of `session`.
local function pay(session: Session)
	assert(ShopSteps.receipt(h, session, KEY, "r1").granted, "expected a purchase")
end

describe("What a Second Chance saved", function()
	it("does not go below 15 however long the way home is", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		pay(session)

		ServerHarness.run(h, EscapeSteps.LONG_SECONDS)
		h.ctx.Hazards.bump(session, "ram")
		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		ServerHarness.run(h, EscapeSteps.LONG_SECONDS)

		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		CartSteps.home(h, session)
		expect(#h.ctx.Pen.entriesOf(session)).toBe(1)
	end)

	it("falls from 50 first, and again after a Calm", function()
		local player, session = PenSteps.seeded(h, A, {})
		EscapeSteps.open(h, player, session)
		pay(session)
		ServerHarness.run(h, 5)
		expect(CartSteps.bar(h, session, 1) < TripConfig.SecondChanceSleep - 5).toBe(true)
		ServerHarness.run(h, EscapeSteps.LONG_SECONDS)

		expect(ServerHarness.act(h, session, "CalmStart", {}).ok).toBe(true)
		ServerHarness.run(h, 2.4)
		local calmed = CartSteps.bar(h, session, 1)
		expect(calmed > TripConfig.ProtectedSleep + 30).toBe(true)
		ServerHarness.run(h, 3)

		expect(CartSteps.bar(h, session, 1) < calmed - 4).toBe(true)
	end)
end)

describe("The end of what a Second Chance saved", function()
	it("is lost when the player dies", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		pay(session)

		ServerHarness.die(h, player)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)

	it("does not keep up a beast of the next trip", function()
		local player, session = PenSteps.seeded(h, A, {})
		EscapeSteps.open(h, player, session)
		pay(session)
		CartSteps.home(h, session)

		local beastId = EscapeSteps.wake(h, session, EscapeSteps.COMMON)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)
end)

describe("A beast loaded after the rescue", function()
	it("wakes up as any other, and the cart it breaks loses them all", function()
		local player, session = CartSteps.enter(h, A)
		local saved = CartSteps.capture(h, session, EscapeSteps.RARE)
		CartSteps.untilAwake(h, session, 1)
		EscapeSteps.emptyCage(h, session)
		pay(session)
		-- Until a check, the bars still fall as with an awake beast beside them.
		EscapeSteps.settle(h)
		local later = CartSteps.capture(h, session, EscapeSteps.RARE)

		CartSteps.untilAwake(h, session, 2)
		EscapeSteps.settle(h)
		expect(CartSteps.bar(h, session, 1) >= TripConfig.ProtectedSleep).toBe(true)
		expect(CartSteps.bar(h, session, 2)).toBe(0)
		EscapeSteps.emptyCage(h, session)

		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(EscapeSteps.stateOf(h, saved)).toBe("Loose")
		expect(EscapeSteps.stateOf(h, later)).toBe("Loose")
	end)
end)

-- Far enough that no beast let go there looks as if it was let go at the start.
local AWAY = Vector3.new(0, 0, 60)
-- A beast lands a few studs from the place, and may have run for a check.
local NEAR = TripConfig.LooseDropStuds + 5

-- Two friends could carry a beast home in turns of 30 s, never paying.
describe("Where a beast that nobody paid for is let go", function()
	it("is where the window opened, not where the player walked to", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = EscapeSteps.open(h, player, session)
		EscapeSteps.ask(h, session)
		CartSteps.teleport(h, session, CartSteps.spotOf(A) + AWAY)
		ServerHarness.run(h, 5)

		h.marketplace:closePrompt(player, KEY, false)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.distance(h, beastId, CartSteps.spotOf(A)) < NEAR).toBe(true)
	end)

	it("is that place too when the player dies or leaves meanwhile", function()
		for _, isDeath in { true, false } do
			local player, session = PenSteps.seeded(h, A + (if isDeath then 0 else 1), {})
			local beastId = EscapeSteps.open(h, player, session)
			local place = CartSteps.spotOf(session.userId)
			CartSteps.teleport(h, session, place + AWAY)
			EscapeSteps.settle(h)

			if isDeath then
				ServerHarness.die(h, player)
			else
				h.players:leave(player)
			end

			expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
			expect(EscapeSteps.distance(h, beastId, place) < NEAR).toBe(true)
		end
	end)
end)

describe("Where the cargo of a window is let go, other cases", function()
	it("is that place for everything in a cart", function()
		local player, session = CartSteps.enter(h, A)
		local awake, asleep = EscapeSteps.load(h, session, EscapeSteps.RARE)
		EscapeSteps.emptyCage(h, session)
		expect(EscapeSteps.view(h, player) ~= nil).toBe(true)
		CartSteps.teleport(h, session, CartSteps.spotOf(A) + AWAY)

		ServerHarness.run(h, EscapeSteps.CLOSED_SECONDS)

		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(EscapeSteps.distance(h, awake, CartSteps.spotOf(A)) < NEAR).toBe(true)
		expect(EscapeSteps.distance(h, asleep, CartSteps.spotOf(A)) < 1).toBe(true)
	end)

	-- Loses a beast at `place`, off the map, and says where it lies once the player is back home.
	local function lostFrom(place: Vector3)
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = CartSteps.capture(h, session, EscapeSteps.RARE)
		CartSteps.teleport(h, session, place)
		CartSteps.untilAwake(h, session, 1)
		EscapeSteps.settle(h)
		expect(EscapeSteps.view(h, player) ~= nil).toBe(true)
		CartSteps.teleport(h, session, CartSteps.spotOf(A))

		ServerHarness.run(h, EscapeSteps.CLOSED_SECONDS)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.distance(h, beastId, CartSteps.spotOf(A)) < NEAR).toBe(true)
	end

	it("is where the player is when the window opened off the map", function()
		lostFrom(Vector3.new(WorldLayout.bounds().size.x, 3, 0))
	end)

	it("is where the player is when the window opened beside a strip, past its wall", function()
		lostFrom(Vector3.new(150, 3, -200))
	end)
end)
