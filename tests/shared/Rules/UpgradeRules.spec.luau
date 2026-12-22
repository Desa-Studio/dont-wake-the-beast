--!strict
-- Tests for UpgradeRules: what each upgrade costs per level, what it gives and when it can be
-- bought (decision D65).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The last level of each upgrade, as the spec gives it.
local SPEC_MAX_LEVELS: { [Economy.UpgradeName]: number } = {
	Pen = 4,
	Feeder = 5,
	CalmKit = 3,
	SoftGrip = 5,
	Cage = 5,
	Suspension = 5,
}

describe("UpgradeRules.price", function()
	it("has the maximum levels of the spec", function()
		for name, maxLevel in SPEC_MAX_LEVELS do
			expect({ name, UpgradeRules.price(name, maxLevel - 1) ~= nil }).toEqual({ name, true })
			expect({ name, UpgradeRules.price(name, maxLevel) }).toEqual({ name })
		end
	end)

	it("prices the next level, and nothing at the top", function()
		expect(UpgradeRules.price("Feeder", 0)).toBe(100)
		expect(UpgradeRules.price("Feeder", 4)).toBe(8000)
		expect(UpgradeRules.price("Feeder", 5)).toBeNil()
		expect(UpgradeRules.price("Pen", 3)).toBe(10000)
	end)

	it("raises every price with the level", function()
		for _, name in Economy.UpgradeNames do
			for level = 1, SPEC_MAX_LEVELS[name] - 1 do
				local before = UpgradeRules.price(name, level - 1) :: number
				local after = UpgradeRules.price(name, level) :: number
				expect({ name, level, after > before }).toEqual({ name, level, true })
			end
		end
	end)
end)

describe("UpgradeRules effects", function()
	it("gives 5 pen space, 10% coins, one Calm charge and 5% slower Sleep per level", function()
		expect(UpgradeRules.penCapacity(0)).toBe(10)
		expect(UpgradeRules.penCapacity(4)).toBe(30)
		expect(UpgradeRules.effect("Feeder", 3)).toBeCloseTo(0.3)
		expect(UpgradeRules.effect("SoftGrip", 5)).toBeCloseTo(0.25)
		expect(UpgradeRules.effect("Pen", 0)).toBe(0)
		expect(UpgradeRules.calmCharges(0)).toBe(2)
		expect(UpgradeRules.calmCharges(1)).toBe(3)
		expect(UpgradeRules.calmCharges(3)).toBe(5)
	end)
end)

describe("UpgradeRules.canBuy", function()
	it("refuses in the order max_level, needs_cart, no_coins", function()
		local function canBuy(name: Economy.UpgradeName, level: number, coins: number)
			return {
				UpgradeRules.canBuy({ name = name, level = level, coins = coins, hasCart = false }),
			}
		end
		expect(canBuy("Cage", 5, 0)).toEqual({ false, "max_level" })
		expect(canBuy("Cage", 0, 1000000)).toEqual({ false, "needs_cart" })
		expect(canBuy("Feeder", 0, 99)).toEqual({ false, "no_coins" })
		expect(canBuy("Feeder", 0, 100)).toEqual({ true })
		expect(canBuy("Feeder", 5, 1000000)).toEqual({ false, "max_level" })
	end)

	it("lets a player with a cart buy Cage", function()
		local input =
			{ name = "Cage" :: Economy.UpgradeName, level = 0, coins = 2000, hasCart = true }
		expect({ UpgradeRules.canBuy(input) }).toEqual({ true })
	end)
end)

describe("UpgradeRules with a broken level", function()
	it("throws on a level out of range", function()
		for _, level in { -1, 6, 1.5, 0 / 0 } do
			expect(function()
				UpgradeRules.price("Feeder", level)
			end).toThrow("level")
			expect(function()
				UpgradeRules.effect("SoftGrip", level)
			end).toThrow("level")
			expect(function()
				UpgradeRules.canBuy({ name = "Feeder", level = level, coins = 0, hasCart = false })
			end).toThrow("level")
		end
		expect(function()
			UpgradeRules.penCapacity(5)
		end).toThrow("level")
		expect(function()
			UpgradeRules.calmCharges(4)
		end).toThrow("level")
	end)
end)
