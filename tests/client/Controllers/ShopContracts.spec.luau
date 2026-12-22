--!strict
-- Tests for the contracts of the sprint 6 controllers (R001-T073): ShopControls, TutorialView and
-- ChatTags boot with the others and ask for nothing, and NetClient hands on the purchase notices
-- of the server. What each controller does is tested by the tasks that fill them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("Sprint 6 controllers", function()
	it("boots every controller of sprint 6", function()
		local shop = ctx.ShopControls
		expect(shop.name).toBe("ShopControls")
		expect(ctx.TutorialView.name).toBe("TutorialView")
		expect(ctx.ChatTags.name).toBe("ChatTags")

		expect(shop.view()).toEqual({ step = 0, passes = {}, forSale = {}, secondChances = 0 })
		expect(shop.isLoaded()).toBe(false)
		expect(shop.escape()).toBeNil()
		expect(shop.isForSale("SpeedX2")).toBe(false)
		expect(shop.isTest("SpeedX2")).toBe(false)
		expect(shop.priceOf("SpeedX2")).toBeNil()
		expect(ctx.TutorialView.view()).toBeNil()
		shop.buy("SpeedX2")
		shop.askSecondChance()
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("has a signal for everything the screens follow", function()
		local shop = ctx.ShopControls
		local signals = {
			shop.Changed,
			shop.EscapeChanged,
			shop.PriceChanged,
			shop.Refused,
			ctx.TutorialView.Changed,
			ctx.NetClient.PurchaseNoticed,
		} :: { any }
		for _, signal in signals do
			expect(type(signal.Connect)).toBe("function")
		end
	end)

	it("has an icon for everything the shop sells", function()
		local Assets = require(StarterPlayer.StarterPlayerScripts.Client.UI.Assets)
		for _, rows in { ShopConfig.Products, ShopConfig.Passes } do
			for _, row in rows do
				expect(Assets.Icons[row.Icon]).never.toBeNil()
			end
		end
	end)
end)

describe("NetClient.PurchaseNoticed", function()
	it("fires a purchase notice and drops a broken one", function()
		local bought: { unknown } = {}
		local bumps = 0
		ctx.NetClient.PurchaseNoticed:Connect(function(notice)
			table.insert(bought, notice)
		end)
		ctx.NetClient.Noticed:Connect(function()
			bumps += 1
		end)
		local pack = { kind = "purchase", key = "CoinsSmall", outcome = "granted", coins = 1000 }
		local step = { kind = "purchase", key = "SpeedX2", outcome = "waiting" }
		ClientHarness.notice(harness, pack)
		ClientHarness.notice(harness, step)
		expect(bought).toEqual({ pack, step } :: { unknown })

		local broken: { unknown } = {
			{ kind = "purchase", outcome = "granted" },
			{ kind = "purchase", key = "SpeedX2", outcome = "stolen" },
			{ kind = "purchase", key = "SpeedX2" },
			{ kind = "purchase", key = "CoinsSmall", outcome = "coins", coins = "many" },
			{ kind = "purchase", key = "CoinsSmall", outcome = "coins", coins = -1 },
			{ kind = "gift", key = "SpeedX2", outcome = "granted" },
		}
		for _, notice in broken do
			ClientHarness.notice(harness, notice)
		end
		expect(#bought).toBe(2)
		expect(bumps).toBe(0)
	end)

	it("knows every outcome the server can answer", function()
		local heard: { string } = {}
		ctx.NetClient.PurchaseNoticed:Connect(function(notice)
			table.insert(heard, notice.outcome)
		end)
		local outcomes = { "granted", "coins", "saved", "rescued", "waiting" }
		for _, outcome in outcomes do
			ClientHarness.notice(harness, { kind = "purchase", key = "SpeedX2", outcome = outcome })
		end
		expect(heard).toEqual(outcomes)
	end)
end)
