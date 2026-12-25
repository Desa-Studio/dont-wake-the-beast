--!strict
-- Tests for Prices: a price Roblox does not give in time is late, which the shop tells the player,
-- and it still counts when it comes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return ShopSteps.configWith({ SpeedX2 = 101 })
end)
jest.mock(ReplicatedStorage.Shared.Rules.ShopIds, function()
	return FakeShop.testGame
end)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- The reads of a price that wait for their answer, in order.
local reads: { thread }
-- The keys PriceChanged fired with.
local heard: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	reads, heard = {}, {}
	harness.priceOf = function(): number?
		table.insert(reads, coroutine.running())
		return coroutine.yield()
	end
	ctx = ClientHarness.boot(harness)
	local Log = require(ReplicatedStorage.Shared.Infra.Log)
	jest.spyOn(Log, "warn").mockImplementation(function() end)
	ctx.ShopControls.PriceChanged:Connect(function(key)
		table.insert(heard, key)
	end)
	-- The time a price may take goes by when a test says so, not while a busy machine gets to it.
	jest.useFakeTimers()
	ShopSteps.push(harness, { forSale = { "SpeedX2" } })
	ctx.PanelControls.open("Shop")
end)

afterEach(function()
	jest.useRealTimers()
	ClientHarness.destroy(harness)
end)

-- Lets pass the time a price may take.
local function waitForPrice()
	jest.advanceTimersByTime((ShopSteps.priceWait + 0.1) * 1000)
end

describe("A price that does not come", function()
	it("is late after a short wait, and counts when it comes", function()
		local shop = ctx.ShopControls
		expect(shop.isPriceLate("SpeedX2")).toBe(false)

		waitForPrice()
		expect(shop.isPriceLate("SpeedX2")).toBe(true)
		expect(heard).toEqual({ "SpeedX2" })

		task.spawn(reads[1], 99)
		expect(shop.isPriceLate("SpeedX2")).toBe(false)
		expect(shop.priceOf("SpeedX2")).toBe(99)
		expect(#heard).toBe(2)
	end)

	it("is late at once when Roblox gives none", function()
		task.spawn(reads[1], nil)

		expect(ctx.ShopControls.isPriceLate("SpeedX2")).toBe(true)
		expect(heard).toEqual({ "SpeedX2" })
		-- The end of the wait has nothing to add.
		waitForPrice()
		expect(#heard).toBe(1)
	end)

	it("is asked for again when the shop opens again", function()
		waitForPrice()
		ctx.PanelControls.close()
		ctx.PanelControls.open("Shop")
		expect(#reads).toBe(2)

		task.spawn(reads[2], 99)
		-- The first answer fails after the second one came.
		task.spawn(reads[1], nil)
		expect(ctx.ShopControls.priceOf("SpeedX2")).toBe(99)
		expect(ctx.ShopControls.isPriceLate("SpeedX2")).toBe(false)
	end)

	it("is not late when it came in time", function()
		task.spawn(reads[1], 99)
		waitForPrice()

		expect(ctx.ShopControls.isPriceLate("SpeedX2")).toBe(false)
		expect(ctx.ShopControls.priceOf("SpeedX2")).toBe(99)
		expect(heard).toEqual({ "SpeedX2" })
	end)
end)
