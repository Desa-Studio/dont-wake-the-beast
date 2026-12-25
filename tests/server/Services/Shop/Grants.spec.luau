--!strict
-- Tests for Shop, grants: what each product gives, and the coins it pays when there is nothing to
-- use it on (decisions D86, D88 and D105).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(script.Parent.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local COMMON = "meadow_common"

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- What a Bag of Coins would pay the player of `session` now.
local function bagNow(session: Session): number
	local rebirths = ShopSteps.profileOf(session).rebirths
	return ShopRules.packCoins("CoinsSmall", h.ctx.Pen.rateOf(session), rebirths)
end

describe("A Speed step", function()
	it("gives the next step of the ladder and says so", function()
		local player, session = PenSteps.seeded(h, A, { speedStep = 1 })
		local bonuses, bought = 0, {}
		h.ctx.Shop.BonusChanged:Connect(function()
			bonuses += 1
		end)
		h.ctx.Shop.Purchased:Connect(function(_session: Session, key: string)
			table.insert(bought, key)
		end)

		ShopSteps.receipt(h, session, "SpeedX4", "r1")
		ServerHarness.run(h, 0.2)

		expect(h.ctx.Shop.speedStep(session)).toBe(2)
		expect({ bonuses, bought }).toEqual({ 1, { "SpeedX4" } })
		expect(ServerHarness.lastState(h, player, "shop")).toEqual({
			step = 2,
			passes = {},
			forSale = {},
			secondChances = 0,
		})
	end)
end)

describe("A pack of coins", function()
	it("pays a pack by what the pen makes", function()
		-- 5 coins a second for 300 s.
		local player, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(5, COMMON) })

		ShopSteps.receipt(h, session, "CoinsSmall", "r1")

		expect(ShopSteps.profileOf(session).coins).toBe(1500)
		expect(ShopSteps.notices(h, player)).toEqual({
			{ kind = "purchase", key = "CoinsSmall", outcome = "granted", coins = 1500 },
		})
	end)

	it("never pays less than the pack showed", function()
		h.marketplace:sell("CoinsSmall")
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(6, COMMON) })
		local shown = bagNow(session)
		expect(ShopSteps.buy(h, session, "CoinsSmall").ok).toBe(true)
		local price = h.ctx.Pen.sell(session, 1, { species = COMMON })
		assert(price.ok, "expected a sale")
		expect(bagNow(session) < shown).toBe(true)

		ShopSteps.receipt(h, session, "CoinsSmall", "r1")

		expect(ShopSteps.profileOf(session).coins).toBe(price.value + shown)
	end)
end)

describe("A pack of coins that changed since it was shown", function()
	it("never pays less than the pack showed, with a rebirth in the middle", function()
		h.marketplace:sell("CoinsSmall")
		local upgrades =
			{ Pen = 0, Feeder = 5, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
		local _, session = PenSteps.seeded(h, A, {
			beasts = PenSteps.beasts(4, COMMON),
			upgrades = upgrades,
			speed = 2000,
			coins = 20000,
		})
		local shown = bagNow(session)
		expect(ShopSteps.buy(h, session, "CoinsSmall").ok).toBe(true)
		expect(ServerHarness.act(h, session, "Rebirth", {}).ok).toBe(true)
		expect(bagNow(session) < shown).toBe(true)

		ShopSteps.receipt(h, session, "CoinsSmall", "r1")

		expect(ShopSteps.profileOf(session).coins).toBe(shown)
	end)

	it("pays more than it showed when the pen makes more", function()
		h.marketplace:sell("CoinsSmall")
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(4, COMMON) })
		expect(ShopSteps.buy(h, session, "CoinsSmall").ok).toBe(true)
		h.ctx.Pen.admit(session, { species = COMMON })

		ShopSteps.receipt(h, session, "CoinsSmall", "r1")

		expect(ShopSteps.profileOf(session).coins).toBe(1500)
	end)
end)

describe("Calm Refill", function()
	it("fills the Calm charges mid trip", function()
		local player, session = PenSteps.seeded(h, A, {})
		local full = h.ctx.Trip.calmChargesOf(session)
		PenSteps.carry(h, player, session)
		ServerHarness.run(h, 2)
		expect(ServerHarness.act(h, session, "CalmStart", {}).ok).toBe(true)
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.4)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(full - 1)

		ShopSteps.receipt(h, session, "CalmRefill", "r1")

		expect(h.ctx.Trip.calmChargesOf(session)).toBe(full)
		expect(h.ctx.Trip.countOf(session)).toBe(1)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "CalmRefill granted" })
	end)

	it("pays coins for a refill with nothing to fill", function()
		local player, session = PenSteps.seeded(h, A, {})

		ShopSteps.receipt(h, session, "CalmRefill", "r1")

		expect(ShopSteps.profileOf(session).coins).toBe(387)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "CalmRefill coins" })
	end)

	it("never turns a cheap step into a cheap bag of coins, with a pen however rich", function()
		local _, session = PenSteps.seeded(h, A, { speedStep = 1 })
		local pen: any = h.ctx.Pen -- Reason: the types let nobody write the API of a service.
		pen.rateOf = function(): number
			return 1000000
		end
		local bag = bagNow(session)

		ShopSteps.receipt(h, session, "SpeedX2", "r1")

		expect(ShopSteps.profileOf(session).coins).toBe(math.floor(bag * 5 / 49))
	end)
end)

describe("Instant Repair", function()
	it("brings the cart back beside a player far from home", function()
		local player, session = CartSteps.enter(h, A)
		CartSteps.breakCart(h, session)

		ShopSteps.receipt(h, session, "InstantRepair", "r1")

		local view = CartSteps.view(h, session)
		expect({ view.mode, view.cage.value, view.repairAt }).toEqual({ "out", 100, nil })
		expect(ShopSteps.profileOf(session).cartBroken).toBe(false)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "InstantRepair granted" })
	end)
end)

describe("Second Chance", function()
	it("saves a Second Chance without a window", function()
		local player, session = PenSteps.seeded(h, A, {})

		ShopSteps.receipt(h, session, "SecondChance", "r1")

		expect(ShopSteps.profileOf(session).secondChances).toBe(1)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SecondChance saved" })
	end)

	it("spends a saved one, and no more than there are", function()
		local player, session = PenSteps.seeded(h, A, { secondChances = 1 })

		expect((h.ctx.Shop.takeSecondChance(session))).toBe(true)
		expect((h.ctx.Shop.takeSecondChance(session))).toBe(false)
		ServerHarness.run(h, 0.2)

		expect(ShopSteps.profileOf(session).secondChances).toBe(0)
		-- Reason: Shop publishes a Types/Shop.ShopView under this key.
		local view = ServerHarness.lastState(h, player, "shop") :: any
		expect(view.secondChances).toBe(0)
	end)
end)
