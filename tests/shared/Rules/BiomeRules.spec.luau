--!strict
-- Tests for BiomeRules: which biomes a player has open, what the next one costs and why it cannot
-- be bought (decision D78).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local BiomeRules = require(ReplicatedStorage.Shared.Rules.BiomeRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local WORLD = { "Meadow", "Swamp", "Canyon" }
-- A server whose Canyon was cut (focus 4 of plan-s5.md).
local WITHOUT_CANYON = { "Meadow", "Swamp" }
-- More coins than any biome costs.
local RICH = 10000000

-- What canBuy answers, as a list a matcher can read.
local function canBuy(owned: { string }, name: string, coins: number, world: { string }): { any }
	return { BiomeRules.canBuy(owned, name, coins, world) }
end

describe("BiomeRules.canBuy", function()
	it("sells Swamp for 40,000 to a player with the coins", function()
		expect(BiomeRules.priceOf("Swamp")).toBe(40000)
		expect(canBuy({}, "Swamp", 40000, WORLD)).toEqual({ true })
	end)

	it("refuses Canyon before Swamp", function()
		expect(canBuy({}, "Canyon", RICH, WORLD)).toEqual({ false, "needs_previous" })
		expect(canBuy({ "Swamp" }, "Canyon", RICH, WORLD)).toEqual({ true })
	end)

	it("refuses a biome already open", function()
		expect(canBuy({ "Swamp" }, "Swamp", 0, WORLD)).toEqual({ false, "already_open" })
		expect(canBuy({}, "Meadow", RICH, WORLD)).toEqual({ false, "already_open" })
	end)

	it("refuses a biome the server does not have", function()
		local owned = { "Swamp", "Canyon" }

		expect(canBuy(owned, "Canyon", RICH, WITHOUT_CANYON)).toEqual({ false, "not_available" })
		expect(BiomeRules.isOpen(owned, "Canyon", WITHOUT_CANYON)).toBe(false)
	end)

	it("refuses without the coins", function()
		expect(canBuy({}, "Swamp", 39999, WORLD)).toEqual({ false, "no_coins" })
		-- The order of the refusals: the biome before comes first.
		expect(canBuy({}, "Canyon", 0, WORLD)).toEqual({ false, "needs_previous" })
	end)
end)

describe("BiomeRules.isOpen and priceOf", function()
	it("always has the first biome open, and it has no price", function()
		expect(BiomeRules.isOpen({}, "Meadow", WORLD)).toBe(true)
		expect(BiomeRules.isOpen({}, "Swamp", WORLD)).toBe(false)
		expect(BiomeRules.isOpen({ "Swamp" }, "Swamp", WORLD)).toBe(true)
		expect(BiomeRules.priceOf("Meadow")).toBeNil()
		expect(BiomeRules.priceOf("Canyon")).toBe(BiomePrices.Canyon)
	end)
end)
