--!strict
-- Tests for ShopControls: what the shop panel and the Second Chance button read and ask for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Three products and a pass that exist in Roblox; the rest, without id.
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return ShopSteps.configWith({
		SpeedX2 = 101,
		CalmRefill = 102,
		SecondChance = 103,
		DoubleCoins = 201,
	})
end)
jest.mock(ReplicatedStorage.Shared.Rules.ShopIds, function()
	return FakeShop.testGame
end)

local WINDOW = table.freeze({ endsAt = 1005, openedAt = 1000, requested = false })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Each price asked to Roblox, as "id" or "id pass", in order.
local asked: { string }
-- What Roblox answers to each id.
local prices: { [number]: number }
-- Set by a test whose fake server holds its answer; afterEach lets it go.
local released = true

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	asked = {}
	prices = { [101] = 99, [102] = 19, [103] = 39, [201] = 299 }
	harness.priceOf = function(id: number, isPass: boolean): number?
		table.insert(asked, if isPass then `{id} pass` else `{id}`)
		return prices[id]
	end
	ctx = ClientHarness.boot(harness)
	released = true
end)

afterEach(function()
	released = true
	ClientHarness.destroy(harness)
end)

describe("ShopControls state", function()
	it("reads the shop state", function()
		local changes = 0
		ctx.ShopControls.Changed:Connect(function()
			changes += 1
		end)

		ShopSteps.push(harness, {
			step = 2,
			passes = { "DoubleCoins" },
			forSale = { "SpeedX2", "SpeedX8" },
			pending = { "AutoCollect" },
			unread = { "Vip" },
		})

		local shop = ctx.ShopControls
		expect(changes).toBe(1)
		expect(shop.view()).toEqual({
			step = 2,
			passes = { "DoubleCoins" },
			forSale = { "SpeedX2", "SpeedX8" },
			secondChances = 0,
			pending = { "AutoCollect" },
			unread = { "Vip" },
		})
		expect(shop.isForSale("SpeedX8")).toBe(true)
		expect(shop.isForSale("CalmRefill")).toBe(false)
		-- For sale without an id: only a trial server does that.
		expect(shop.isTest("SpeedX8")).toBe(true)
		expect(shop.isTest("SpeedX2")).toBe(false)
		expect(shop.isTest("CoinsSmall")).toBe(false)
	end)
end)

describe("ShopControls with a broken state", function()
	it("ignores a broken shop state", function()
		local good = { step = 1, passes = {}, forSale = { "SpeedX4" }, secondChances = 1 }
		ShopSteps.push(harness, good)
		local warn = jest.spyOn(require(ReplicatedStorage.Shared.Infra.Log), "warn")
		warn.mockImplementation(function() end)
		local broken: { unknown } = {
			"shop",
			{ step = 1, passes = {}, forSale = {} },
			{ step = 9, passes = {}, forSale = {}, secondChances = 0 },
			{ step = 0.5, passes = {}, forSale = {}, secondChances = 0 },
			{ step = 0, passes = "Vip", forSale = {}, secondChances = 0 },
			{ step = 0, passes = {}, forSale = { 7 }, secondChances = 0 },
			{ step = 0, passes = {}, forSale = {}, secondChances = -1 },
			{ step = 0, passes = {}, forSale = {}, secondChances = 0, pending = "Vip" },
			{ step = 0, passes = {}, forSale = {}, secondChances = 0, unread = { 7 } },
		}
		for _, value in broken do
			ShopSteps.pushRaw(harness, { shop = value })
		end

		expect(warn).toHaveBeenCalledTimes(#broken)
		expect(ctx.ShopControls.view()).toEqual(good)
	end)
end)

describe("ShopControls arrivals", function()
	it("is not loaded until the state arrives", function()
		expect(ctx.ShopControls.isLoaded()).toBe(false)

		ShopSteps.push(harness, {})

		expect(ctx.ShopControls.isLoaded()).toBe(true)
	end)

	it("follows the escape window and drops a broken one", function()
		local heard: { unknown } = {}
		ctx.ShopControls.EscapeChanged:Connect(function(view)
			table.insert(heard, view or "closed")
		end)
		local warn = jest.spyOn(require(ReplicatedStorage.Shared.Infra.Log), "warn")
		warn.mockImplementation(function() end)

		ShopSteps.pushRaw(harness, { escape = WINDOW })
		ShopSteps.pushRaw(harness, { escape = { endsAt = 1005, openedAt = 1000 } })
		expect(ctx.ShopControls.escape()).toEqual(WINDOW)
		ShopSteps.pushRaw(harness, {}, { "escape" })

		expect(ctx.ShopControls.escape()).toBeNil()
		expect(heard).toEqual({ WINDOW, "closed" } :: { unknown })
		expect(warn).toHaveBeenCalledTimes(1)
	end)
end)

describe("ShopControls prices", function()
	it("asks for each price once", function()
		local arrived: { string } = {}
		ctx.ShopControls.PriceChanged:Connect(function(key)
			table.insert(arrived, key)
		end)
		ShopSteps.push(harness, { forSale = { "SpeedX2", "SpeedX4", "DoubleCoins" } })
		expect(asked).toEqual({})

		ctx.PanelControls.open("Shop")
		ctx.PanelControls.close()
		ctx.PanelControls.open("Shop")

		-- SpeedX4 has no id: there is no price to ask for.
		expect(asked).toEqual({ "101", "201 pass" })
		expect(arrived).toEqual({ "SpeedX2", "DoubleCoins" })
		expect(ctx.ShopControls.priceOf("SpeedX2")).toBe(99)
		expect(ctx.ShopControls.priceOf("DoubleCoins")).toBe(299)
		expect(ctx.ShopControls.priceOf("SpeedX4")).toBeNil()
	end)

	it("asks for what goes on sale while the panel is open", function()
		ctx.PanelControls.open("Shop")

		ShopSteps.push(harness, { forSale = { "SpeedX2" } })
		ShopSteps.push(harness, { forSale = { "SpeedX2", "CalmRefill" } })

		expect(asked).toEqual({ "101", "102" })
	end)

	it("asks for the Second Chance price before any window", function()
		ShopSteps.push(harness, { forSale = { "SpeedX2", "SecondChance" } })

		expect(asked).toEqual({ "103" })
		expect(ctx.ShopControls.priceOf("SecondChance")).toBe(39)
	end)
end)

describe("ShopControls prices that failed", function()
	it("asks again when a window opens without a price", function()
		prices = {}
		ShopSteps.push(harness, { forSale = { "SecondChance" } })
		ShopSteps.push(harness, { step = 1, forSale = { "SecondChance" } })
		expect(asked).toEqual({ "103" })

		prices = { [103] = 39 }
		ShopSteps.pushRaw(harness, { escape = WINDOW })
		ShopSteps.pushRaw(harness, { escape = WINDOW })

		expect(asked).toEqual({ "103", "103" })
		expect(ctx.ShopControls.priceOf("SecondChance")).toBe(39)
	end)

	it("survives a price that throws", function()
		local warn = jest.spyOn(require(ReplicatedStorage.Shared.Infra.Log), "warn")
		warn.mockImplementation(function() end)
		local working = harness.priceOf
		harness.priceOf = function(id: number): number?
			if id == 101 then
				error("Roblox is away")
			end
			return if id == 102 then 0 / 0 else 299
		end
		ShopSteps.push(harness, { forSale = { "SpeedX2", "CalmRefill", "DoubleCoins" } })

		ctx.PanelControls.open("Shop")
		expect(ctx.ShopControls.priceOf("SpeedX2")).toBeNil()
		expect(ctx.ShopControls.priceOf("CalmRefill")).toBeNil()
		expect(ctx.ShopControls.priceOf("DoubleCoins")).toBe(299)

		harness.priceOf = working
		ctx.PanelControls.close()
		ctx.PanelControls.open("Shop")
		expect(asked).toEqual({ "101", "102" })
		expect(ctx.ShopControls.priceOf("SpeedX2")).toBe(99)
	end)
end)

describe("ShopControls requests", function()
	it("sends one request for a double tap", function()
		released = false
		local function hold(): unknown
			while not released do
				task.wait()
			end
			return Result.ok(true)
		end
		harness.answers = { BuyProduct = hold, BuyPass = hold, SecondChanceRequest = hold }
		local heard: { string } = {}
		ctx.ShopControls.AskingChanged:Connect(function(key)
			table.insert(heard, key)
		end)

		for _ = 1, 2 do
			ctx.ShopControls.buy("SpeedX2")
			ctx.ShopControls.buy("DoubleCoins")
			ctx.ShopControls.askSecondChance()
		end

		expect(ClientHarness.sentNames(harness)).toEqual({
			"BuyProduct",
			"BuyPass",
			"SecondChanceRequest",
		})
		expect(harness.sent[1].args).toEqual({ key = "SpeedX2" })
		expect(harness.sent[2].args).toEqual({ key = "DoubleCoins" })
		expect(ctx.ShopControls.isAsking("SpeedX2")).toBe(true)
		expect(ctx.ShopControls.isAsking("SpeedX4")).toBe(false)

		released = true
		-- One for each that is asked for and one for each that was answered.
		Stage.waitFor(function(): boolean
			return #heard >= 6
		end)
		expect(ctx.ShopControls.isAsking("SpeedX2")).toBe(false)
		expect(#heard).toBe(6)
		ctx.ShopControls.buy("SpeedX2")
		expect(#harness.sent).toBe(4)
	end)
end)

describe("ShopControls closed prompts", function()
	it("tells the server that the prompt of a product closed, by key", function()
		harness.productClosed:Fire(harness.userId, 103, false)
		harness.productClosed:Fire(harness.userId, 101, true)

		expect(ClientHarness.sentNames(harness)).toEqual({ "PromptClosed", "PromptClosed" })
		expect(harness.sent[1].args).toEqual({ key = "SecondChance", isPurchased = false })
		expect(harness.sent[2].args).toEqual({ key = "SpeedX2", isPurchased = true })
	end)

	it("says nothing of another player nor of what the game does not sell", function()
		harness.productClosed:Fire(harness.userId + 1, 103, false)
		harness.productClosed:Fire(harness.userId, 999, false)
		harness.productClosed:Fire(harness.userId, 0, false)
		-- A pass is not a product.
		harness.productClosed:Fire(harness.userId, 201, true)

		expect(harness.sent).toEqual({})
	end)
end)

describe("ShopControls refusals", function()
	it("fires Refused with the code", function()
		harness.answers.BuyProduct = function()
			return Result.fail("busy")
		end
		local codes: { string } = {}
		-- The button is free again by the time the player reads why.
		ctx.ShopControls.Refused:Connect(function(code)
			table.insert(codes, `{code} {ctx.ShopControls.isAsking("CoinsSmall")}`)
		end)

		ctx.ShopControls.buy("CoinsSmall")

		expect(codes).toEqual({ "busy false" })
	end)
end)
