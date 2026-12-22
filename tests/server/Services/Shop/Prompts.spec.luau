--!strict
-- Tests for Shop, prompts: when the server opens the prompt of Roblox and why it refuses, one
-- prompt at a time, and a product that is not sold again until its receipt is done, whichever of
-- the receipt and the close comes first (decisions D85 and D86).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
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

type Session = Context.Session

local A = 8000000001
local BAG = 1000
local OPENED = { ok = true, value = true }
local BUSY = { ok = false, code = "busy" }

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	local Log = require(ReplicatedStorage.Shared.Infra.Log)
	jest.spyOn(Log, "warn").mockImplementation(function() end)
	h.marketplace:sell(table.unpack(ShopTypes.ProductKeys :: { string }))
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function refusal(code: string): Context.ActionResult
	return { ok = false, code = code }
end

-- The keys of the prompts opened so far.
local function opened(): { string }
	local keys = {}
	for _, prompt in h.marketplace.prompts do
		table.insert(keys, prompt.key)
	end
	return keys
end

-- The player spends a Calm charge on a beast they carry.
local function spendCalm(session: Session)
	ServerHarness.run(h, 2)
	assert(ServerHarness.act(h, session, "CalmStart", {}).ok, "expected a Calm")
	ServerHarness.run(h, TripConfig.CalmSeconds + 0.4)
end

describe("BuyProduct refusals", function()
	it("opens no prompt for an empty id", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, {})

		-- Also when there would be other reasons.
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(refusal("coming_soon"))
		expect(ShopSteps.buy(h, session, "SpeedX8")).toEqual(refusal("coming_soon"))
		expect(ShopSteps.buyPass(h, session, "DoubleCoins")).toEqual(refusal("coming_soon"))
		expect(opened()).toEqual({})
	end)

	it("refuses while the profile is loading", function()
		local player = h.players:join(A)
		local session = assert(h.ctx.PlayerSession.get(player), "expected a session")

		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(refusal("not_ready"))
		expect(opened()).toEqual({})
	end)

	it("sells only the next step of the ladder", function()
		local _, session = PenSteps.seeded(h, A, { speedStep = 1 })

		expect(ShopSteps.buy(h, session, "SpeedX8")).toEqual(refusal("needs_previous"))
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(refusal("already_owned"))
		expect(ShopSteps.buy(h, session, "SpeedX4")).toEqual(OPENED)
		expect(h.marketplace.prompts).toEqual({ { userId = A, key = "SpeedX4" } })
	end)
end)

describe("BuyProduct reasons of each product", function()
	it("sells no help that would do nothing", function()
		local player, session = CartSteps.enter(h, A)
		expect(ShopSteps.buy(h, session, "InstantRepair")).toEqual(refusal("cart_fine"))
		expect(ShopSteps.buy(h, session, "CalmRefill")).toEqual(refusal("calm_full"))
		expect(opened()).toEqual({})

		CartSteps.breakCart(h, session)
		expect(ShopSteps.buy(h, session, "InstantRepair")).toEqual(OPENED)
		h.marketplace:closePrompt(player, "InstantRepair", false)
	end)

	it("says busy before the reasons of each product", function()
		local _, session = PenSteps.seeded(h, A, {})
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(OPENED)

		for _, key in { "SpeedX4", "CalmRefill", "InstantRepair" } do
			expect(ShopSteps.buy(h, session, key)).toEqual(BUSY)
		end
	end)
end)

describe("One prompt at a time", function()
	it("opens one prompt at a time", function()
		local player, session = PenSteps.seeded(h, A, {})
		local other, otherSession = PenSteps.seeded(h, A + 1, {})
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(OPENED)
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(BUSY)
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(BUSY)
		-- Each player has their own.
		expect(ShopSteps.buy(h, otherSession, "CoinsSmall")).toEqual(OPENED)
		h.marketplace:closePrompt(other, "CoinsSmall", false)
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(BUSY)

		h.marketplace:closePrompt(player, "SpeedX2", false)
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(OPENED)
	end)

	it("lets the player buy again after a prompt that never closed", function()
		local _, session = PenSteps.seeded(h, A, {})
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(OPENED)
		h.clock:advance(58)
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(BUSY)

		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(OPENED)
	end)

	it("tells its peers that a prompt closed", function()
		local player, session = PenSteps.seeded(h, A, {})
		local closes: { unknown } = {}
		h.ctx.Shop.PromptClosed:Connect(function(closed: Session, key: string, isPurchased: boolean)
			table.insert(closes, { closed == session, key, isPurchased })
		end)
		expect(h.ctx.Shop.prompt(session, "SecondChance")).toEqual(OPENED)
		expect(h.ctx.Shop.prompt(session, "SecondChance")).toEqual(BUSY)

		h.marketplace:closePrompt(player, "SecondChance", true)

		expect(closes).toEqual({ { true, "SecondChance", true } })
	end)
end)

describe("A product whose receipt comes after the close", function()
	it("does not sell the same product again before its receipt", function()
		local player, session = PenSteps.seeded(h, A, {})
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(OPENED)
		h.marketplace:closePrompt(player, "SpeedX2", true)

		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(BUSY)
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(OPENED)
		h.marketplace:closePrompt(player, "CoinsSmall", false)
		ShopSteps.receipt(h, session, "SpeedX2", "r1")

		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(refusal("already_owned"))
	end)

	it("sells it again when its receipt never comes", function()
		local player, session = PenSteps.seeded(h, A, {})
		ShopSteps.buy(h, session, "SpeedX2")
		h.marketplace:closePrompt(player, "SpeedX2", true)
		h.clock:advance(58)
		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(BUSY)

		expect(ShopSteps.buy(h, session, "SpeedX2")).toEqual(OPENED)
	end)
end)

describe("A product whose receipt comes before the close", function()
	it("sells a product again at once when its receipt came first and the close second", function()
		local player, session = PenSteps.seeded(h, A, {})
		PenSteps.carry(h, player, session)
		spendCalm(session)

		for _, key: ShopTypes.ProductKey in { "CoinsSmall", "CalmRefill" } :: { any } do
			expect(ShopSteps.buy(h, session, key)).toEqual(OPENED)
			expect(ShopSteps.receipt(h, session, key, key).granted).toBe(true)
			if key == "CalmRefill" then
				spendCalm(session)
			end
			h.marketplace:closePrompt(player, key, true)
			-- With no time passed since the close.
			expect(ServerHarness.act(h, session, "BuyProduct", { key = key })).toEqual(OPENED)
			h.marketplace:closePrompt(player, key, false)
		end
	end)

	it("keeps it busy while a receipt that came first is still saving", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.store:holdSaves()
		ShopSteps.buy(h, session, "CoinsSmall")
		ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		h.marketplace:closePrompt(player, "CoinsSmall", true)
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(BUSY)

		h.store:finishSaves()
		ShopSteps.pass(h, 0)

		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(OPENED)
	end)
end)

describe("An older receipt of the same product", function()
	it("neither frees the product nor takes the place of the new receipt", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.store:failSaves(3)
		local older = ShopSteps.receipt(h, session, "CoinsSmall", "old")
		ShopSteps.giveUpSaving(h)
		expect(older.granted).toBe(false)

		-- Roblox sends the old one again with the new purchase, while its prompt is open.
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(OPENED)
		expect(ShopSteps.receipt(h, session, "CoinsSmall", "old").granted).toBe(true)
		h.marketplace:closePrompt(player, "CoinsSmall", true)
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(BUSY)
		expect(ShopSteps.receipt(h, session, "CoinsSmall", "new").granted).toBe(true)

		-- Each was granted by its own id, once.
		expect(ShopSteps.profileOf(session).coins).toBe(2 * BAG)
		expect(ShopSteps.profileOf(session).purchaseIds).toEqual({ "old", "new" })
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(OPENED)
	end)

	it("does not forget what the new pack showed", function()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(6, "meadow_common") })
		h.store:failSaves(3)
		ShopSteps.receipt(h, session, "CoinsSmall", "old")
		ShopSteps.giveUpSaving(h)
		expect(ShopSteps.buy(h, session, "CoinsSmall")).toEqual(OPENED)
		ShopSteps.receipt(h, session, "CoinsSmall", "old")
		assert(h.ctx.Pen.sell(session, 1, { species = "meadow_common" }).ok, "expected a sale")
		local before = ShopSteps.profileOf(session).coins

		ShopSteps.receipt(h, session, "CoinsSmall", "new")

		-- 6 coins a second for 300 s, as shown, and not 5.
		expect(ShopSteps.profileOf(session).coins - before).toBe(1800)
	end)
end)
