--!strict
-- Tests for Shop, receipts: what was paid is granted exactly once, or the receipt stays unconfirmed
-- so that Roblox sends it again (decision D86, E10 and E17). When the profile, the player or the
-- save fail is in ReceiptTiming.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)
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

local A = 8000000001
local BAG = 1000
local LEFTOVER = table.freeze({ SpeedX2 = 102, SpeedX4 = 183, SpeedX16 = 795 })

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A receipt that comes again", function()
	it("repairs once for a receipt that arrives twice", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.breakCart(h, session)

		expect(ShopSteps.receipt(h, session, "InstantRepair", "r1").granted).toBe(true)
		expect(CartSteps.view(h, session).mode).toBe("out")
		CartSteps.breakCart(h, session)
		expect(ShopSteps.receipt(h, session, "InstantRepair", "r1").granted).toBe(true)

		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(ShopSteps.profileOf(session).coins).toBe(0)
	end)

	it("grants once when both copies arrive together", function()
		local player, session = PenSteps.seeded(h, A, {})
		local rises = 0
		h.ctx.Wallet.CoinsChanged:Connect(function()
			rises += 1
		end)
		h.store:holdSaves()

		local first = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		local second = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		expect({ first.done, second.done }).toEqual({ false, false })
		h.store:finishSaves()
		ShopSteps.pass(h, 0)
		ShopSteps.pass(h, 0)

		expect({ first.granted, second.granted }).toEqual({ true, true })
		expect(rises).toBe(1)
		expect(ShopSteps.profileOf(session).coins).toBe(BAG)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "CoinsSmall granted" })
	end)

	it("grants once across two sessions", function()
		local player, session = PenSteps.seeded(h, A, {})
		expect(ShopSteps.receipt(h, session, "CoinsSmall", "r1").granted).toBe(true)
		h.players:leave(player)

		local back, again = ServerHarness.enter(h, A, CartSteps.MEADOW)
		expect(ShopSteps.receipt(h, again, "CoinsSmall", "r1").granted).toBe(true)

		expect(ShopSteps.profileOf(again).coins).toBe(BAG)
		expect(ShopSteps.outcomes(h, back)).toEqual({})
	end)
end)

describe("A Speed step out of order", function()
	it("keeps an x4 receipt pending without x2", function()
		local player, session = PenSteps.seeded(h, A, {})

		expect(ShopSteps.receipt(h, session, "SpeedX4", "r4").granted).toBe(false)
		expect(ShopSteps.receipt(h, session, "SpeedX4", "r4").granted).toBe(false)

		expect(ShopSteps.profileOf(session).speedStep).toBe(0)
		expect(ShopSteps.profileOf(session).purchaseIds).toEqual({})
		expect(ShopSteps.outcomes(h, player)).toEqual({ "SpeedX4 waiting" })
	end)

	it("delivers a waiting x4 as soon as x2 arrives", function()
		local player, session = PenSteps.seeded(h, A, {})
		ShopSteps.receipt(h, session, "SpeedX4", "r4")

		expect(ShopSteps.receipt(h, session, "SpeedX2", "r2").granted).toBe(true)
		expect(ShopSteps.profileOf(session).speedStep).toBe(2)
		expect(PenSteps.saved(h, A).purchaseIds).toEqual({ "r2", "r4" })

		expect(ShopSteps.receipt(h, session, "SpeedX4", "r4").granted).toBe(true)
		expect(ShopSteps.profileOf(session).speedStep).toBe(2)
		expect(ShopSteps.profileOf(session).coins).toBe(0)
		expect(ShopSteps.outcomes(h, player)).toEqual({
			"SpeedX4 waiting",
			"SpeedX2 granted",
			"SpeedX4 granted",
		})
	end)

	it("delivers every waiting step in order, and pays for the one that is twice", function()
		local _, session = PenSteps.seeded(h, A, {})
		ShopSteps.receipt(h, session, "SpeedX8", "r8")
		ShopSteps.receipt(h, session, "SpeedX4", "r4")
		ShopSteps.receipt(h, session, "SpeedX4", "r4-again")

		ShopSteps.receipt(h, session, "SpeedX2", "r2")

		expect(ShopSteps.profileOf(session).speedStep).toBe(3)
		expect(ShopSteps.profileOf(session).coins).toBe(LEFTOVER.SpeedX4)
		expect(#ShopSteps.profileOf(session).purchaseIds).toBe(4)
	end)
end)

describe("A Speed step in another session, or twice", function()
	it("delivers a waiting step to a player who came back", function()
		local player, session = PenSteps.seeded(h, A, {})
		ShopSteps.receipt(h, session, "SpeedX4", "r4")
		h.players:leave(player)
		local _, again = ServerHarness.enter(h, A, CartSteps.MEADOW)
		ShopSteps.receipt(h, again, "SpeedX2", "r2")
		expect(ShopSteps.profileOf(again).speedStep).toBe(1)

		expect(ShopSteps.receipt(h, again, "SpeedX4", "r4").granted).toBe(true)
		expect(ShopSteps.profileOf(again).speedStep).toBe(2)
	end)

	it("pays a few coins for a cheap step the player already has", function()
		local player, session = PenSteps.seeded(h, A, {})

		expect(ShopSteps.receipt(h, session, "SpeedX2", "r1").granted).toBe(true)
		expect(ShopSteps.receipt(h, session, "SpeedX2", "r2").granted).toBe(true)

		expect(ShopSteps.profileOf(session).speedStep).toBe(1)
		expect(ShopSteps.profileOf(session).coins).toBe(LEFTOVER.SpeedX2)
		expect(ShopSteps.notices(h, player)[2]).toEqual({
			kind = "purchase",
			key = "SpeedX2",
			outcome = "coins",
			coins = LEFTOVER.SpeedX2,
		})
	end)

	it("pays a bag of coins for a repeated step from x32 on", function()
		local _, session = PenSteps.seeded(h, A, { speedStep = 8 })

		expect(ShopSteps.receipt(h, session, "SpeedX16", "r1").granted).toBe(true)
		expect(ShopSteps.profileOf(session).coins).toBe(LEFTOVER.SpeedX16)
		expect(ShopSteps.receipt(h, session, "SpeedX32", "r2").granted).toBe(true)
		expect(ShopSteps.profileOf(session).coins).toBe(LEFTOVER.SpeedX16 + BAG)
		expect(ShopSteps.profileOf(session).speedStep).toBe(8)
	end)
end)

-- Pays for `key` as the player `userId`, whose profile is `fields`, and checks the invariant: either
-- it is granted, seen and never repeated, or nothing changes and the receipt stays open.
local function checkPaid(userId: number, key: ShopTypes.ProductKey, fields: PenSteps.Saved)
	local player, session = PenSteps.seeded(h, userId, fields)
	local before = ShopSteps.holdings(h, session)
	local id = `{userId}`

	local granted = ShopSteps.receipt(h, session, key, id).granted
	local after = ShopSteps.holdings(h, session)
	local told = #ShopSteps.notices(h, player)
	local again = ShopSteps.receipt(h, session, key, id).granted

	expect({ key, told, #ShopSteps.notices(h, player) }).toEqual({ key, 1, 1 })
	expect({ key, again }).toEqual({ key, granted })
	expect(ShopSteps.holdings(h, session)).toEqual(after)
	expect(table.find(after.ids, id) ~= nil).toBe(granted)
	after.ids = before.ids
	if granted then
		expect(after).never.toEqual(before)
	else
		expect(after).toEqual(before)
	end
	h.players:leave(player)
end

describe("Every product", function()
	it("never takes a payment for nothing", function()
		local profiles: { PenSteps.Saved } = {
			{},
			-- Every step bought, and a cart that is whole.
			{ speedStep = 8, secondChances = 3, rebirths = 2 },
			{ rebirths = 2, cartBroken = true },
		}
		local userId = A
		for _, key in ShopTypes.ProductKeys do
			for _, fields in profiles do
				userId += 1
				checkPaid(userId, key, fields)
			end
		end
	end)
end)

describe("A receipt that cannot be granted", function()
	it("answers no for a product it does not know", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local player, session = PenSteps.seeded(h, A, {})

		local decision = h.marketplace:receipt(A, nil, "r1")

		expect({ decision.done, decision.granted }).toEqual({ true, false })
		expect(Log.counter("Shop", "unknown_product")).toBe(1)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(ShopSteps.profileOf(session).purchaseIds).toEqual({})
		expect(ShopSteps.outcomes(h, player)).toEqual({})
	end)

	it("changes nothing when a grant throws before it gives", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local player, session = PenSteps.seeded(h, A, {})
		local rateOf = jest.spyOn(h.ctx.Pen, "rateOf").mockImplementation(function()
			error("a beast nobody knows")
		end)
		local before = ShopSteps.holdings(h, session)

		expect(ShopSteps.receipt(h, session, "CoinsSmall", "r1").granted).toBe(false)
		expect(ShopSteps.holdings(h, session)).toEqual(before)
		expect(ShopSteps.outcomes(h, player)).toEqual({})
		expect(Log.counter("Shop", "grant_failed")).toBe(1)

		-- Once it works, the same receipt is granted.
		rateOf.mockRestore()
		expect(ShopSteps.receipt(h, session, "CoinsSmall", "r1").granted).toBe(true)
		expect(ShopSteps.profileOf(session).coins).toBe(BAG)
	end)
end)

describe("A grant that fails after it gave", function()
	it("counts as granted, once", function()
		jest.spyOn(Log, "warn").mockImplementation(function() end)
		local player, session = CartSteps.enter(h, A)
		CartSteps.breakCart(h, session)
		-- The cart is already whole in the profile when its body fails.
		local Body = require(ServerScriptService.Server.Services.Carts.Body)
		local place = jest.spyOn(Body, "place").mockImplementation(function()
			error("no body")
		end)

		expect(ShopSteps.receipt(h, session, "InstantRepair", "r1").granted).toBe(true)
		expect(place).toHaveBeenCalledTimes(1)
		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(ShopSteps.holdings(h, session).cartBroken).toBe(false)
		expect(ShopSteps.outcomes(h, player)).toEqual({ "InstantRepair granted" })
		expect(Log.counter("Carts", "repair_failed")).toBe(1)
		-- Whoever paid sees it whole.
		ServerHarness.step(h, 0.2)
		expect((CartSteps.sent(h, player) :: any).mode).toBe("out")

		-- Sent again, it repairs nothing more and pays no coins.
		place.mockRestore()
		CartSteps.breakCart(h, session)
		expect(ShopSteps.receipt(h, session, "InstantRepair", "r1").granted).toBe(true)
		expect(CartSteps.view(h, session).mode).toBe("broken")
		expect(ShopSteps.profileOf(session).coins).toBe(0)
	end)
end)

describe("What a grant saves", function()
	it("never saves the coins without the receipt", function()
		local _, session = PenSteps.seeded(h, A, {})
		-- Any service may save when the coins change, before the receipt asks for its own save.
		h.ctx.Wallet.CoinsChanged:Connect(function()
			h.ctx.Persistence.saveNow(session)
		end)
		h.store:holdSaves()

		ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		h.store:finishSaves(1)

		expect(PenSteps.saved(h, A).coins).toBe(BAG)
		expect(PenSteps.saved(h, A).purchaseIds).toEqual({ "r1" })
	end)

	it("never saves the repair without the receipt", function()
		local _, session = CartSteps.enter(h, A)
		CartSteps.breakCart(h, session)
		ServerHarness.run(h, 10)
		expect(PenSteps.saved(h, A).cartBroken).toBe(true)
		h.store:holdSaves()

		ShopSteps.receipt(h, session, "InstantRepair", "r1")
		h.store:finishSaves(1)

		expect(PenSteps.saved(h, A).cartBroken).toBe(false)
		expect(PenSteps.saved(h, A).purchaseIds).toEqual({ "r1" })
	end)
end)
