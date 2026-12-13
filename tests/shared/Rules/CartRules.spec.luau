--!strict
-- Tests for CartRules: which cart a player pulls, its slots and cage, the weight of its load, the
-- faster drain while a beast in it is awake, the cage as a function of time and the repair.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local cartFor = CartRules.cartFor
local cageStart = CartRules.cageStart
local cageAt = CartRules.cageAt

-- The first cart; every player who reaches these tests' rules has one.
local function firstCart(): Carts.CartRow
	local row = cartFor(1)
	assert(row, "the first cart must exist")
	return row
end

describe("CartRules.cartFor and indexFor", function()
	it("uses the most advanced cart the player has, the last row past the table", function()
		local third = cartFor(3)
		local fifth = cartFor(5)
		local last = cartFor(#Carts.Carts)
		assert(third and fifth and last, "carts 3, 5 and the last must exist")

		expect(cartFor(0)).toBeNil()
		expect(firstCart().Slots).toBe(2)
		expect(third.Cage).toBe(200)
		expect(fifth.Slots).toBe(last.Slots)
		expect(CartRules.indexFor(9)).toBe(#Carts.Carts)
		expect(CartRules.indexFor(0)).toBe(0)
	end)
end)

describe("CartRules.cageMax, loadWeight and drainFactor", function()
	it("adds 25 cage per Cage level", function()
		expect(CartRules.cageMax(firstCart(), 0)).toBe(100)
		expect(CartRules.cageMax(firstCart(), 5)).toBe(225)
	end)

	it("counts half the weight of a load in the cart", function()
		expect(CartRules.loadWeight(70)).toBe(35)
		expect(CartRules.loadWeight(0)).toBe(0)
	end)

	it("drains the other bars 50 % faster while any beast is awake", function()
		expect(CartRules.drainFactor(0)).toBe(1)
		expect(CartRules.drainFactor(1)).toBe(1.5)
		expect(CartRules.drainFactor(2)).toBe(1.5)
	end)
end)

describe("CartRules.cageRate", function()
	it("hurts the cage by the cageDamage of every awake beast", function()
		expect(CartRules.cageRate({ "meadow_common", "meadow_epic" })).toBe(23)
		expect(CartRules.cageRate({})).toBe(0)
	end)
end)

describe("CartRules cage over time", function()
	it("loses cage health as a function of time and never goes below 0", function()
		expect(cageAt(cageStart(100, 10, 5), 20)).toBe(50)
		expect(cageAt(cageStart(100, 10, 5), 40)).toBe(0)
		expect(cageAt(cageStart(100, 10, 5), 5)).toBe(100)
	end)

	it("rewrites the cage at the moment its rate changes", function()
		expect(cageAt(CartRules.cageSet(cageStart(100, 0, 10), 4, 0), 100)).toBe(60)
		expect(CartRules.emptyAt(cageStart(100, 0, 20))).toBe(5)
		expect(CartRules.emptyAt(cageStart(100, 0, 0))).toBe(math.huge)
	end)

	it("says an empty cage is empty from its at, even while nothing hurts it", function()
		expect(CartRules.emptyAt(cageStart(0, 7, 0))).toBe(7)
		expect(CartRules.emptyAt(cageStart(0, 7, 5))).toBe(7)
		expect(CartRules.emptyAt(CartRules.cageSet(cageStart(100, 0, 10), 30, 0))).toBe(30)
	end)

	it("returns the same state when the rate does not change", function()
		local state = cageStart(100, 0, 10)

		expect(CartRules.cageSet(state, 4, 10)).toBe(state)
	end)

	it("hands out frozen states", function()
		local state = cageStart(100, 0, 10)

		expect(table.isfrozen(state)).toBe(true)
		expect(table.isfrozen(CartRules.cageSet(state, 4, 0))).toBe(true)
	end)
end)

describe("CartRules.repairAt", function()
	it("brings a broken cart back 20 s after its owner arrives", function()
		expect(CartRules.repairAt(1000)).toBe(1020)
	end)
end)

describe("CartRules refusals of counts, weights and moments", function()
	it("refuses numbers a caller should never pass", function()
		expect(function()
			cartFor(-1)
		end).toThrow("whole number")
		expect(function()
			cartFor(1.5)
		end).toThrow("whole number")
		expect(function()
			CartRules.loadWeight(0 / 0)
		end).toThrow("finite")
		expect(function()
			cageStart(100, 0, -1)
		end).toThrow("rate")
	end)

	it("refuses a moment that is not a finite number", function()
		expect(function()
			cageStart(100, 0 / 0, 5)
		end).toThrow("now")
		expect(function()
			CartRules.cageSet(cageStart(100, 0, 5), math.huge, 0)
		end).toThrow("now")
	end)

	it("refuses counts and weights that are not whole or finite", function()
		expect(function()
			CartRules.indexFor(1.5)
		end).toThrow("indexFor")
		expect(function()
			CartRules.loadWeight(math.huge)
		end).toThrow("finite")
		expect(function()
			CartRules.drainFactor(-1)
		end).toThrow("whole number")
		expect(function()
			CartRules.drainFactor(0.5)
		end).toThrow("whole number")
	end)
end)

describe("CartRules refusals of the cage", function()
	it("refuses cage numbers, levels and species the game lacks", function()
		expect(function()
			cageStart(-1, 0, 5)
		end).toThrow("value")
		expect(function()
			CartRules.cageSet(cageStart(100, 0, 5), 1, -1)
		end).toThrow("rate")
		expect(function()
			CartRules.cageSet(cageStart(100, 0, 5), 1, 0 / 0)
		end).toThrow("rate")
		expect(function()
			CartRules.cageMax(firstCart(), 6)
		end).toThrow("Cage")
		expect(function()
			CartRules.cageRate({ "no_such_beast" })
		end).toThrow("no_such_beast")
	end)
end)
