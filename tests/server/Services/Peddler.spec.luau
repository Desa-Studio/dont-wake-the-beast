--!strict
-- Tests for Peddler: what he sells each player in a visit, that a purchase charges and gives or does neither, once
-- per visit wherever the player goes, and only by his side while he sells (spec 009, K).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local TreadmillConfig = require(ReplicatedStorage.Shared.Config.Treadmill)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PeddlerSteps = require(ReplicatedStorage.Tests.server.Services.PeddlerSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local RICH = { coins = 1e9, beasts = PenSteps.beasts(2, "meadow_common") }
local ACTION = "BuyFromPeddler"

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function stockOf(player: Player): Peddler.StockView?
	-- Reason: Peddler publishes a StockView under this key.
	return ServerHarness.lastState(h, player, "peddler") :: Peddler.StockView?
end

-- The shelf of `player` that has `goods` in this visit, and the offer.
local function find(player: Player, goods: string): (number, Peddler.Offer)
	local stock = assert(stockOf(player), "expected his stock")
	for shelf, offer in stock.offers do
		if offer.goods == goods then
			return shelf, offer
		end
	end
	error(`nobody sells {goods} in this visit`)
end

local function buy(session: Context.Session, shelf: number): any
	local visit = PeddlerRules.at(h.ctx.Night.now()).visit
	return ServerHarness.act(h, session, ACTION, { visit = visit, shelf = shelf })
end

describe("What the peddler brings", function()
	it("reaches who is in the game when he comes and who enters later", function()
		local player = PenSteps.seeded(h, A, RICH)
		expect(stockOf(player)).toBeNil()

		PeddlerSteps.open(h)
		local later = PenSteps.seeded(h, A + 1, RICH)

		expect(#assert(stockOf(player), "stock").offers).toBe(3)
		expect(stockOf(later)).toEqual(stockOf(player))
		-- Neither ever bought from him.
		expect(assert(stockOf(player), "stock").isNew).toBe(true)
	end)

	it("has no species the player never brought, however far they can go", function()
		local biomes = { "Swamp", "Canyon", "Frost", "Volcano" }
		local player = PenSteps.seeded(h, A, { coins = 1e9, beasts = RICH.beasts, biomes = biomes })
		PeddlerSteps.open(h)

		local _, offer = find(player, "Beast")

		expect(offer.species).toBe("meadow_common")
	end)

	it("is gone with the next night", function()
		local player = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)

		PeddlerSteps.nextNight(h)

		expect(stockOf(player)).toBeNil()
	end)

	it("keeps its price while the pen makes more and more", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h, "Speed")
		local before = select(2, find(player, "Speed")).price

		h.ctx.Pen.admit(session, { species = "volcano_epic", mutation = "Shadow" })
		ServerHarness.run(h, 1)

		expect(select(2, find(player, "Speed")).price).toBe(before)
	end)
end)

describe("Buying from the peddler", function()
	it("charges the price and puts the beast in the pen", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)
		PeddlerSteps.toHim(h, session)
		local shelf, offer = find(player, "Beast")

		expect(buy(session, shelf).ok).toBe(true)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(1e9 - offer.price)
		local pen = h.ctx.Pen.entriesOf(session)
		expect(#pen).toBe(3)
		expect(pen[3]).toEqual({
			species = offer.species,
			mutation = offer.mutation,
			size = offer.size,
		})
	end)

	it("is new for the index, with its reward to collect, as one brought home", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)
		-- One like those they have would be nothing new.
		while select(2, find(player, "Beast")).mutation == nil do
			PeddlerSteps.nextNight(h)
			PeddlerSteps.open(h)
		end
		PeddlerSteps.toHim(h, session)
		local shelf, offer = find(player, "Beast")
		local species, form = offer.species or "", offer.mutation or "Normal"

		buy(session, shelf)
		ServerHarness.run(h, 1)

		local profile = assert(session.profile, "a profile")
		expect(profile.collection[species][form]).toBe(true)
		expect(profile.collectionDue[species][form]).toBe(true)
	end)
end)

describe("What is no beast", function()
	it("gives the Speed it says", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h, "Speed")
		PeddlerSteps.toHim(h, session)
		local shelf, offer = find(player, "Speed")
		local before = h.ctx.Treadmill.speedOf(session)

		expect(buy(session, shelf).ok).toBe(true)

		expect(h.ctx.Treadmill.speedOf(session)).toBe(before + assert(offer.amount, "amount"))
	end)

	it("gives an Energy Drink that lasts as long as any other", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h, "Drink")
		PeddlerSteps.toHim(h, session)
		local shelf, offer = find(player, "Drink")

		local at = h.clock:now()

		expect(buy(session, shelf).ok).toBe(true)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(1e9 - offer.price)
		ServerHarness.run(h, 1)
		local ends = assert(ServerHarness.lastState(h, player, "drinkUntil"), "a drink") :: number
		expect(ends - at).toBe(TreadmillConfig.DrinkSeconds)
	end)

	it("keeps a Second Chance for the player", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h, "Chance")
		PeddlerSteps.toHim(h, session)
		local profile = assert(session.profile, "a profile")
		local before = profile.secondChances

		expect(buy(session, (find(player, "Chance"))).ok).toBe(true)

		expect(profile.secondChances).toBe(before + 1)
	end)
end)

describe("What was bought from the peddler", function()
	it("sells each thing once, and says so", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)
		PeddlerSteps.toHim(h, session)
		local shelf = find(player, "Beast")
		buy(session, shelf)
		ServerHarness.run(h, 1)

		expect(assert(stockOf(player), "stock").offers[shelf].isSold).toBe(true)
		expect(buy(session, shelf)).toEqual({ ok = false, code = "sold_out" })
		expect(#h.ctx.Pen.entriesOf(session)).toBe(3)
	end)

	it("sells it no more to who leaves and comes back, and again in his next visit", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)
		local visit = PeddlerRules.at(h.ctx.Night.now()).visit
		PeddlerSteps.toHim(h, session)
		buy(session, 1)
		local profile = assert(session.profile, "a profile")
		expect(profile.peddler).toEqual({ visit = visit, shelves = { 1 } })

		local again = PenSteps.seeded(h, A + 1, {
			coins = 1e9,
			peddler = { visit = visit, shelves = { 1 } },
		})
		expect(assert(stockOf(again), "stock").offers[1].isSold).toBe(true)
		expect(assert(stockOf(again), "stock").isNew).toBe(false)

		PeddlerSteps.nextNight(h)
		PeddlerSteps.open(h)
		expect(assert(stockOf(player), "stock").offers[1].isSold).toBe(false)
		expect(assert(stockOf(player), "stock").isNew).toBe(false)
	end)
end)

-- Whether a refusal left the coins, the pen and what was sold as they were.
local function expectNothing(session: Context.Session, coins: number, beasts: number)
	expect(h.ctx.Wallet.balanceOf(session)).toBe(coins)
	expect(#h.ctx.Pen.entriesOf(session)).toBe(beasts)
	expect(assert(session.profile, "a profile").peddler.shelves).toEqual({})
end

describe("What the peddler refuses, and takes nothing for", function()
	it("a beast without room in the pen", function()
		local saved = { coins = 1e9, beasts = PenSteps.beasts(10, "meadow_common") }
		local player, session = PenSteps.seeded(h, A, saved)
		PeddlerSteps.open(h)
		PeddlerSteps.toHim(h, session)

		expect(buy(session, (find(player, "Beast")))).toEqual({ ok = false, code = "pen_full" })
		expectNothing(session, 1e9, 10)
	end)

	it("what the player cannot pay", function()
		local player, session = PenSteps.seeded(h, A, { coins = 10 })
		PeddlerSteps.open(h)
		PeddlerSteps.toHim(h, session)

		expect(buy(session, (find(player, "Beast")))).toEqual({ ok = false, code = "no_coins" })
		expectNothing(session, 10, 0)
	end)

	it("who is not by his side", function()
		local _, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)

		expect(buy(session, 1)).toEqual({ ok = false, code = "too_far" })
		expectNothing(session, 1e9, 2)
	end)

	it("who asks before he opens, once he closed or for another visit", function()
		local _, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.toHim(h, session)
		local GONE = { ok = false, code = "peddler_gone" }
		expect(buy(session, 1)).toEqual(GONE)

		PeddlerSteps.open(h)
		local visit = PeddlerRules.at(h.ctx.Night.now()).visit
		local old = { visit = visit - Config.EveryNights, shelf = 1 }
		expect(ServerHarness.act(h, session, ACTION, old)).toEqual(GONE)

		PeddlerSteps.goTo(h, PeddlerRules.at(h.ctx.Night.now()).closesAt)
		expect(buy(session, 1)).toEqual(GONE)
		expectNothing(session, 1e9, 2)
	end)
end)

describe("A beast of the peddler in the Dream Bed", function()
	it("sleeps and wakes up bigger as any other, with its mutation", function()
		local player, session = PenSteps.seeded(h, A, RICH)
		PeddlerSteps.open(h)
		local shelf, offer = find(player, "Beast")
		-- A big one would not grow: until the visit he brings another one.
		while offer.size do
			PeddlerSteps.nextNight(h)
			PeddlerSteps.open(h)
			shelf, offer = find(player, "Beast")
		end
		PeddlerSteps.toHim(h, session)
		expect(buy(session, shelf).ok).toBe(true)
		local pen = h.ctx.Pen.entriesOf(session)
		local bought = pen[#pen]
		expect(bought.mutation).toBe("Golden")

		local args = {
			index = #pen,
			species = bought.species,
			mutation = bought.mutation,
			size = bought.size,
			on = true,
		}
		expect(ServerHarness.act(h, session, "DreamBed", args).ok).toBe(true)
		ServerHarness.step(h, 601)

		expect(h.ctx.Pen.entriesOf(session)[#pen]).toEqual({
			species = bought.species,
			mutation = "Golden",
			size = "Large",
		})
	end)
end)
