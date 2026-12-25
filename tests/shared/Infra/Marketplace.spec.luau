--!strict
-- Tests for Marketplace: what the game names by key reaches Roblox by id and back, and a receipt is
-- closed only by a handler that says it was granted (decisions D85 and D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Reason: a test cannot create a real Player; the marketplace reads only its UserId.
local PLAYER = ({ UserId = 7 } :: any) :: Player
local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet

-- A shop with two rows that exist in Roblox. The marketplace is required after this, or it would
-- read the game's own.
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return {
		Products = {
			CoinsSmall = { TestId = 101, LiveId = 9101 },
			SpeedX2 = { TestId = 0, LiveId = 9000 },
		},
		Passes = {
			DoubleCoins = { TestId = 202, LiveId = 9202 },
			AutoCollect = { TestId = 0, LiveId = 9000 },
		},
	}
end)
jest.mock(ReplicatedStorage.Shared.Rules.ShopIds, function()
	return FakeShop.testGame
end)

local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Marketplace = require(ReplicatedStorage.Shared.Infra.Marketplace)
local ReceiptDesk = require(ReplicatedStorage.Shared.Infra.ReceiptDesk)

-- Reason: stands in for MarketplaceService, whose callback is written and never read.
local service: any
local marketplace: Shop.Marketplace
-- What was asked of the service, as texts.
local asked: { string }
local ownership: { Owned: boolean, Active: boolean }

local function ask(what: string): (self: unknown, player: Player, id: number) -> ()
	return function(_self: unknown, player: Player, id: number)
		table.insert(asked, `{what} {player.UserId} {id}`)
	end
end

beforeEach(function()
	asked = {}
	ownership = { Owned = false, Active = false }
	service = {
		PromptProductPurchaseFinished = Signal.new(),
		PromptGamePassPurchaseFinished = Signal.new(),
		PromptProductPurchase = ask("product"),
		PromptGamePassPurchase = ask("pass"),
		GetPassOwnershipAsync = function(_self: unknown, _player: Player, id: number): unknown
			table.insert(asked, `owns {id}`)
			return ownership
		end,
	}
	marketplace = Marketplace.over(service, ReceiptDesk.open(service))
	jest.spyOn(Log, "warn").mockImplementation(function() end)
end)

-- What Roblox hears about a receipt of the product `id`.
local function receipt(id: number): Enum.ProductPurchaseDecision
	return service.ProcessReceipt({ PurchaseId = "p1", PlayerId = 7, ProductId = id })
end

describe("Marketplace receipts", function()
	it("says no to every receipt until somebody handles them", function()
		expect(receipt(101)).toBe(NOT_YET)
	end)

	it("hands over the receipt by key and closes it only when it was granted", function()
		local got: { Shop.Receipt } = {}
		local answer: any = true
		marketplace.onReceipt(function(taken: Shop.Receipt): boolean
			table.insert(got, taken)
			return answer
		end)

		expect(receipt(101)).toBe(GRANTED)
		answer = false
		expect(receipt(101)).toBe(NOT_YET)
		answer = nil
		expect(receipt(101)).toBe(NOT_YET)
		expect(got[1]).toEqual({ purchaseId = "p1", userId = 7, key = "CoinsSmall" })
	end)

	it("leaves the key out for a product it does not know", function()
		local got: Shop.Receipt? = nil
		marketplace.onReceipt(function(taken: Shop.Receipt): boolean
			got = taken
			return taken.key ~= nil
		end)

		-- Id 0 is nothing of Roblox's, not a row that is not for sale.
		for _, id in { 999, 0 } do
			expect(receipt(id)).toBe(NOT_YET)
			expect(got).toEqual({ purchaseId = "p1", userId = 7 })
		end
	end)

	it("says no when the handler throws", function()
		marketplace.onReceipt(function(): boolean
			error("the shop failed")
		end)

		expect(receipt(101)).toBe(NOT_YET)
	end)
end)

local FOR_SALE: { [string]: boolean } =
	{ CoinsSmall = true, DoubleCoins = true, SpeedX2 = false, AutoCollect = false, Vip = false }

describe("Marketplace prompts", function()
	it("sells only what has an id, by its id", function()
		for key, isForSale in FOR_SALE do
			expect({ key, marketplace.isForSale(key) }).toEqual({ key, isForSale })
			marketplace.prompt(PLAYER, key)
		end

		table.sort(asked)
		expect(asked).toEqual({ "pass 7 202", "product 7 101" })
	end)

	it(
		"says by key which prompt of a pass closed, and nothing of what is not the game's",
		function()
			local closes: { unknown } = {}
			marketplace.PromptClosed:Connect(
				function(player: Player, key: string, isPurchased: boolean)
					table.insert(closes, { player.UserId, key, isPurchased })
				end
			)

			service.PromptGamePassPurchaseFinished:Fire(PLAYER, 202, false)
			service.PromptGamePassPurchaseFinished:Fire(PLAYER, 101, true)

			expect(closes).toEqual({ { 7, "DoubleCoins", false } })
		end
	)

	it("leaves the prompt of a product to the word of its own player", function()
		local closes: { string } = {}
		marketplace.PromptClosed:Connect(function(_: Player, key: string)
			table.insert(closes, key)
		end)

		service.PromptProductPurchaseFinished:Fire(7, 101, false)
		service.PromptProductPurchaseFinished:Fire(7, 101, true)

		expect(closes).toEqual({})
		expect(#service.PromptProductPurchaseFinished:GetConnections()).toBe(0)
	end)
end)

describe("Marketplace passes", function()
	it("reads Active, which counts a free trial, and asks nothing for an empty id", function()
		expect(marketplace.ownsPass(PLAYER, "DoubleCoins")).toBe(false)
		ownership = { Owned = false, Active = true }
		expect(marketplace.ownsPass(PLAYER, "DoubleCoins")).toBe(true)
		expect(marketplace.ownsPass(PLAYER, "AutoCollect")).toBe(false)

		expect(asked).toEqual({ "owns 202", "owns 202" })
	end)
end)
