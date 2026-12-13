--!strict
-- Tests for CoinPileRules: how many coins a pen draws for the coins on it, and how big (D14).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CoinPileRules = require(ReplicatedStorage.Shared.Rules.CoinPileRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("CoinPileRules.pile", function()
	it("draws nothing for less than one coin", function()
		for _, value in { 0, 0.5 } do
			local pile = CoinPileRules.pile(value)

			expect(pile.count).toBe(0)
			expect(pile.scale).toBe(1)
		end
	end)

	it("draws one coin per 10 up to 20", function()
		expect(CoinPileRules.pile(1).count).toBe(1)
		expect(CoinPileRules.pile(95).count).toBe(10)
		expect(CoinPileRules.pile(200).count).toBe(20)
		expect(CoinPileRules.pile(200).scale).toBe(1)
	end)

	it("draws 20 coins at most, 1.85 times as big, for 10,000 (E16)", function()
		local pile = CoinPileRules.pile(10000)

		expect(pile.count).toBe(20)
		expect(pile.scale).toBeCloseTo(1.849, 3)
	end)

	it("never grows a coin past 3 times", function()
		expect(CoinPileRules.pile(1e9).scale).toBe(3)
	end)

	it("never shrinks as the value grows", function()
		local value, last = 0, CoinPileRules.pile(0)
		while value <= 1e6 do
			value = math.max(1, value * 1.5)
			local pile = CoinPileRules.pile(value)

			expect(pile.count >= last.count).toBe(true)
			expect(pile.scale >= last.scale).toBe(true)
			last = pile
		end
	end)
end)
