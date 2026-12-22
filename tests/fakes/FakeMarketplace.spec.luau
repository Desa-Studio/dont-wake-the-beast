--!strict
-- Tests for FakeMarketplace: the double has to answer, wait and fail the way the specs of the shop
-- count on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: a test cannot create a real Player; the fake reads only its UserId.
local PLAYER = ({ UserId = 7 } :: any) :: Player

-- Reads the pass `key` in a thread of its own; `value` is nil until the read ends.
local function read(market: Shop.Marketplace, key: Shop.PassKey): { value: boolean? }
	local answer: { value: boolean? } = {}
	task.spawn(function()
		answer.value = market.ownsPass(PLAYER, key)
	end)
	return answer
end

describe("FakeMarketplace selling", function()
	it("sells only what a test puts on sale and notes each prompt", function()
		local fake = FakeMarketplace.new()
		local market = fake:asMarketplace()
		expect(market.isForSale("SpeedX2")).toBe(false)

		fake:sell("SpeedX2", "Vip")
		market.prompt(PLAYER, "SpeedX2")

		expect(market.isForSale("SpeedX2")).toBe(true)
		expect(market.isForSale("Vip")).toBe(true)
		expect(market.isForSale("SpeedX4")).toBe(false)
		expect(fake.prompts).toEqual({ { userId = 7, key = "SpeedX2" } })
	end)

	it("tells who listens that a prompt closed", function()
		local fake = FakeMarketplace.new()
		local heard: { unknown } = {}
		fake:asMarketplace().PromptClosed
			:Connect(function(player: Player, key: string, bought: boolean)
				table.insert(heard, { player.UserId, key, bought } :: { unknown })
			end)

		fake:closePrompt(PLAYER, "CoinsSmall", false)

		expect(heard).toEqual({ { 7, "CoinsSmall", false } :: { unknown } })
	end)
end)

describe("FakeMarketplace receipts", function()
	it("keeps the decision open until the handler answers", function()
		local fake = FakeMarketplace.new()
		local waiting: thread? = nil
		local got: Shop.Receipt? = nil
		fake:asMarketplace().onReceipt(function(receipt: Shop.Receipt): boolean
			got = receipt
			waiting = coroutine.running()
			return coroutine.yield()
		end)

		local decision = fake:receipt(7, "CoinsSmall", "id-1")
		expect(decision).toEqual({ done = false })
		expect(got).toEqual({ purchaseId = "id-1", userId = 7, key = "CoinsSmall" })

		task.spawn(assert(waiting, "expected a handler that waits"), true)
		expect(decision).toEqual({ done = true, granted = true })
	end)
end)

describe("FakeMarketplace passes", function()
	it("knows the passes a test gives, by player", function()
		local fake = FakeMarketplace.new()
		local market = fake:asMarketplace()
		fake:own(7, "Vip", true)
		fake:own(8, "DoubleCoins", true)

		expect(market.ownsPass(PLAYER, "Vip")).toBe(true)
		expect(market.ownsPass(PLAYER, "DoubleCoins")).toBe(false)
		fake:own(7, "Vip", false)
		expect(market.ownsPass(PLAYER, "Vip")).toBe(false)
	end)

	it("throws the reads it is told to fail", function()
		local fake = FakeMarketplace.new()
		local market = fake:asMarketplace()
		fake:failOwns(1)

		expect(function()
			market.ownsPass(PLAYER, "Vip")
		end).toThrow("ownsPass")
		expect(market.ownsPass(PLAYER, "Vip")).toBe(false)
	end)

	it("holds the reads until each key, or all of them, is released", function()
		local fake = FakeMarketplace.new()
		local market = fake:asMarketplace()
		fake:own(7, "DoubleCoins", true)
		fake:holdOwns()
		local coins, collect, vip =
			read(market, "DoubleCoins"), read(market, "AutoCollect"), read(market, "Vip")

		fake:releaseOwns("DoubleCoins")
		expect({ coins, collect, vip }).toEqual({ { value = true }, {}, {} })
		-- A key once released no longer waits; the others still do.
		expect(read(market, "DoubleCoins").value).toBe(true)
		expect(read(market, "Vip").value).toBeNil()

		fake:releaseOwns()
		expect({ collect, vip }).toEqual({ { value = false }, { value = false } })
		expect(read(market, "Vip").value).toBe(false)
	end)
end)
