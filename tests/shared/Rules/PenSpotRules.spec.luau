--!strict
-- Tests for the spots of the beasts of a pen: each one keeps its own while it is there (decision D128).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PenSpotRules = require(ReplicatedStorage.Shared.Rules.PenSpotRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SPOTS = 6
local A: Economy.PenEntry = { species = "meadow_common" }
local B: Economy.PenEntry = { species = "meadow_rare" }
local GOLDEN: Economy.PenEntry = { species = "meadow_common", mutation = "Golden" }
local LARGE: Economy.PenEntry = { species = "meadow_common", size = "Large" }

local function settle(
	held: { PenSpotRules.Held },
	entries: { Economy.PenEntry }
): { PenSpotRules.Held }
	return PenSpotRules.settle(held, entries, SPOTS)
end

local function spotsOf(held: { PenSpotRules.Held }): { number }
	local spots = {}
	for index, beast in held do
		spots[index] = beast.spot
	end
	return spots
end

describe("PenSpotRules.settle", function()
	it("fills an empty pen spot after spot", function()
		expect(spotsOf(settle({}, { A, B, GOLDEN }))).toEqual({ 1, 2, 3 })
	end)

	it("moves no beast when one before them is sold", function()
		local before = settle({}, { A, B, GOLDEN, LARGE })
		local after = settle(before, { B, GOLDEN, LARGE })
		expect(spotsOf(after)).toEqual({ 2, 3, 4 })
		for index, beast in after do
			expect(beast).toBe(before[index + 1])
		end
	end)

	it("gives a new beast the first spot that is free", function()
		local held = settle({}, { A, B, GOLDEN })
		held = settle(held, { A, GOLDEN })
		expect(spotsOf(settle(held, { A, GOLDEN, LARGE, B }))).toEqual({ 1, 3, 2, 4 })
	end)

	it("empties the spot of the one sold and not that of one just like it", function()
		local held = settle({}, { A, B, A })
		expect(spotsOf(settle(held, { B, A }))).toEqual({ 2, 3 })
	end)

	it("tells apart a mutation and a size", function()
		local held = settle({}, { GOLDEN, LARGE, A })
		expect(spotsOf(settle(held, { A }))).toEqual({ 3 })
	end)

	it("keeps the spots when the pen comes in another order", function()
		local held = settle({}, { A, B, GOLDEN })
		expect(spotsOf(settle(held, { GOLDEN, A, B }))).toEqual({ 3, 1, 2 })
	end)

	it("shows the first beasts of a pen above its spots", function()
		local many = table.create(SPOTS + 2, A)
		many[SPOTS + 1] = B
		local held = settle({}, many)
		expect(#held).toBe(SPOTS)
		table.remove(many, 1)
		expect(settle(held, many)[SPOTS].entry).toBe(B)
	end)
end)
