--!strict
-- Tests for BirthRules: how big a beast that has just come to the world is as it grows, and who sees it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Births = require(ReplicatedStorage.Shared.Config.Births)
local BirthRules = require(ReplicatedStorage.Shared.Rules.BirthRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("BirthRules.sizeAt", function()
	it("starts as a sprout and ends at its size", function()
		expect(BirthRules.sizeAt(0)).toBeCloseTo(Births.From, 5)
		expect(BirthRules.sizeAt(1)).toBe(1)
		expect(BirthRules.sizeAt(3)).toBe(1)
	end)

	it("goes a little over its size on the way, and never under a sprout", function()
		local most: number = 0
		local least: number = math.huge
		for step = 0, 50 do
			local size = BirthRules.sizeAt(step / 50)
			most = math.max(most, size)
			least = math.min(least, size)
		end
		expect(most > 1.02 and most < 1.2).toBe(true)
		expect(least >= Births.From).toBe(true)
	end)
end)

describe("BirthRules.isNew", function()
	it("is so for a moment after it was born", function()
		expect(BirthRules.isNew(100, 100.2)).toBe(true)
		expect(BirthRules.isNew(100, 100 + Births.NewSeconds + 0.1)).toBe(false)
	end)

	it("forgives clocks that are a little apart, and says no without a time", function()
		expect(BirthRules.isNew(100, 99.9)).toBe(true)
		expect(BirthRules.isNew(nil, 100)).toBe(false)
		expect(BirthRules.isNew("soon", 100)).toBe(false)
	end)
end)

describe("BirthRules.isSeen", function()
	it("sees what is ahead and near", function()
		expect(BirthRules.isSeen(Vector3.new(0, 0, -20))).toBe(true)
		expect(BirthRules.isSeen(Vector3.new(18, -2, -20))).toBe(true)
	end)

	it("does not see what is behind, to a side or far", function()
		expect(BirthRules.isSeen(Vector3.new(0, 0, 20))).toBe(false)
		expect(BirthRules.isSeen(Vector3.new(60, 0, -10))).toBe(false)
		expect(BirthRules.isSeen(Vector3.new(0, 0, -(Births.Studs + 1)))).toBe(false)
	end)
end)
