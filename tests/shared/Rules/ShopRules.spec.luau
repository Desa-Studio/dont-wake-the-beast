--!strict
-- Tests for ShopRules: the Speed ladder, the multipliers, what a coin pack and a leftover pay,
-- and the receipts a profile remembers (decisions D85, D88 and D105).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local PACKS: { ShopTypes.CoinPack } = { "CoinsSmall", "CoinsMedium", "CoinsLarge" }
-- What each step of the ladder is sold as, the first one first (decision D139).
local LADDER: { ShopTypes.ProductKey } = {
	"SpeedX2",
	"SpeedX4",
	"SpeedX8",
	"SpeedX16",
	"SpeedX32",
	"SpeedX64",
	"SpeedX128",
	"SpeedX256",
}
-- Nothing on the pen, a fraction, and from a small pen to a huge one.
local PRODUCTIONS = { 0, 3.337, 25, 1000, 1000000 }
local LAST_REBIRTH = #Rebirth.Steps

-- What the three packs pay, smallest first.
local function payouts(coinsPerSecond: number, rebirths: number): { number }
	local amounts = {}
	for index, pack in PACKS do
		amounts[index] = ShopRules.packCoins(pack, coinsPerSecond, rebirths)
	end
	return amounts
end

-- Calls `check` for every number of rebirths and every production.
local function everyPlayer(check: (coinsPerSecond: number, rebirths: number) -> ())
	for rebirths = 0, LAST_REBIRTH do
		for _, coinsPerSecond in PRODUCTIONS do
			check(coinsPerSecond, rebirths)
		end
	end
end

describe("ShopRules ladder", function()
	it("knows the step each Speed product buys", function()
		for step, key in LADDER do
			expect(ShopRules.stepOf(key)).toBe(step)
			expect(ShopRules.keyOf(step)).toBe(key)
			expect(Shop.Products[key]).never.toBeNil()
		end
		expect(ShopRules.stepOf("SpeedX1")).toBeNil()
		expect(ShopRules.keyOf(0)).toBeNil()
		expect(ShopRules.keyOf(#LADDER + 1)).toBeNil()
		expect(ShopRules.stepOf("CoinsSmall")).toBeNil()
	end)

	it("offers only the step after the one the player has", function()
		for current = 0, 9 do
			for step = 0, 9 do
				local offered = step == current + 1 and step <= 8
				expect({ current, step, ShopRules.canBuyStep(current, step) }).toEqual({
					current,
					step,
					offered,
				})
			end
		end
	end)

	it("multiplies by the highest step", function()
		for step, multiplier in { 1, 2, 4, 8, 16, 32, 64, 128, 256 } do
			expect(ShopRules.speedMultiplier(step - 1)).toBe(multiplier)
		end
	end)

	it("throws on a step the ladder lacks", function()
		for _, step in { 9, -1, 1.5 } do
			expect(function()
				ShopRules.speedMultiplier(step)
			end).toThrow("step")
		end
	end)

	it("doubles with the pass and adds VIP on top", function()
		expect(ShopRules.coinsMultiplier(false, false)).toBe(1)
		expect(ShopRules.coinsMultiplier(true, false)).toBe(2)
		expect(ShopRules.coinsMultiplier(false, true)).toBeCloseTo(1.1)
		expect(ShopRules.coinsMultiplier(true, true)).toBeCloseTo(2.2)
	end)
end)

describe("ShopRules.packCoins", function()
	it("never pays less than the floor of a pack", function()
		expect(ShopRules.packCoins("CoinsSmall", 0, 1)).toBe(1000)
		expect(ShopRules.packCoins("CoinsSmall", 3, 1)).toBe(1000)
		expect(ShopRules.packCoins("CoinsSmall", 25, 1)).toBe(7500)
		expect(ShopRules.packCoins("CoinsMedium", 25, 1)).toBe(45000)
	end)

	it("never pays more than its share of the next rebirth", function()
		expect(payouts(25, 0)).toEqual({ 2000, 8000, 20000 })
		expect(payouts(250, 1)).toEqual({ 15000, 60000, 150000 })
		-- With nine done the tenth, the last one, still caps.
		expect(payouts(1000000000, 9)).toEqual({ 32000000, 128000000, 320000000 })
		for rebirths = 0, LAST_REBIRTH - 1 do
			local cost = Rebirth.Steps[rebirths + 1].Coins
			for _, coinsPerSecond in PRODUCTIONS do
				for _, pack in PACKS do
					local paid = ShopRules.packCoins(pack, coinsPerSecond, rebirths)
					expect(paid).toBeLessThanOrEqual(Shop.Packs[pack].Share * cost)
				end
			end
		end
	end)

	it("pays a new player what fits", function()
		expect(payouts(0, 0)).toEqual({ 1000, 8000, 20000 })
	end)

	it("has no cap after the last rebirth", function()
		expect(ShopRules.packCoins("CoinsLarge", 1000000, LAST_REBIRTH)).toBe(7200000000)
		expect(payouts(0, LAST_REBIRTH)).toEqual({ 1000, 8000, 40000 })
	end)
end)

describe("ShopRules.packCoins across the game", function()
	it("still pays more in a bigger pack", function()
		everyPlayer(function(coinsPerSecond, rebirths)
			local amounts = payouts(coinsPerSecond, rebirths)
			expect(amounts[2]).toBeGreaterThan(amounts[1])
			expect(amounts[3]).toBeGreaterThan(amounts[2])
		end)
	end)

	it("pays whole coins", function()
		expect(ShopRules.packCoins("CoinsSmall", 3.337, 1)).toBe(1001)
		-- 1001.7 coins: rounded down, never to the nearest.
		expect(ShopRules.packCoins("CoinsSmall", 3.339, 1)).toBe(1001)
		everyPlayer(function(coinsPerSecond, rebirths)
			for _, amount in payouts(coinsPerSecond, rebirths) do
				expect(amount % 1).toBe(0)
			end
			expect(ShopRules.unusedCoins(coinsPerSecond, rebirths) % 1).toBe(0)
		end)
	end)
end)

describe("ShopRules leftovers", function()
	it("never pays more for a leftover than for a bag of coins", function()
		expect(ShopRules.unusedCoins(0, 0)).toBe(400)
		expect(ShopRules.unusedCoins(25, 0)).toBe(2000)
		expect(ShopRules.unusedCoins(25, 1)).toBe(3000)
		everyPlayer(function(coinsPerSecond, rebirths)
			local bag = ShopRules.packCoins("CoinsSmall", coinsPerSecond, rebirths)
			expect(ShopRules.unusedCoins(coinsPerSecond, rebirths)).toBeLessThanOrEqual(bag)
		end)
	end)

	it("pays a repeated step as a leftover up to x16 and with a bag of coins from x32", function()
		for step = 1, 4 do
			expect(ShopRules.packForOwnedStep(step)).toBeNil()
		end
		for step = 5, 8 do
			expect(ShopRules.packForOwnedStep(step)).toBe("CoinsSmall")
		end
	end)

	it("never pays a repeated step with a pack that costs more than the step", function()
		for step, key in LADDER do
			local pack = ShopRules.packForOwnedStep(step)
			local worth = if pack then Shop.Products[pack].PlannedRobux else 0
			expect(worth).toBeLessThanOrEqual(Shop.Products[key].PlannedRobux)
		end
	end)

	it("throws for a repeated step that is not sold", function()
		for _, step in { 0, 9, 1.5 } do
			expect(function()
				ShopRules.packForOwnedStep(step)
			end).toThrow("step")
		end
	end)
end)

describe("ShopRules.remember", function()
	it("adds the id last to a copy of the list", function()
		local ids = table.freeze({ "a", "b" })
		expect(ShopRules.remember(ids, "c")).toEqual({ "a", "b", "c" })
		expect(ids).toEqual({ "a", "b" })
	end)

	it("keeps the 300 latest purchase ids", function()
		local ids = {}
		for index = 1, 300 do
			ids[index] = `id{index}`
		end
		local kept = ShopRules.remember(ids, "new")
		expect(#kept).toBe(300)
		expect(kept[1]).toBe("id2")
		expect(kept[300]).toBe("new")
		expect(#ids).toBe(300)
		expect(ids[1]).toBe("id1")
	end)
end)
