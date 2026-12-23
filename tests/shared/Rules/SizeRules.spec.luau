--!strict
-- Tests for SizeRules: which size a beast is born with and what that size does to its weight, to
-- its coins and to how big it is (decision D96).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local RARE = "meadow_rare"

describe("SizeRules", function()
	it("rolls small, large and normal at their chances", function()
		local got = {}
		for index, roll in { 0, 0.149, 0.15, 0.249, 0.25, 1 } do
			got[index] = SizeRules.sizeFor(roll) or "normal"
		end

		expect(got).toEqual({ "Small", "Small", "Large", "Large", "normal", "normal" })
	end)

	it("makes the large one heavier and dearer", function()
		expect(SizeRules.weight(RARE)).toBe(35)
		expect(SizeRules.weight(RARE, "Large")).toBe(43.75)
		expect(SizeRules.weight(RARE, "Small")).toBe(28)
		expect(SizeRules.coins()).toBe(1)
		expect(SizeRules.coins("Large")).toBe(1.5)
		expect(SizeRules.coins("Small")).toBe(0.8)
	end)

	it("gives every size the scale of the drawing", function()
		expect(SizeRules.scale()).toBe(1)
		for _, size in Beast.Sizes do
			expect(SizeRules.scale(size)).toBe(CreatureView.Sizes[size])
		end
	end)

	it("knows the largest one of each species: a Legendary is always normal", function()
		expect(SizeRules.largest("meadow_rare")).toBe(CreatureView.Sizes.Large)
		expect(SizeRules.largest("meadow_legendary")).toBe(1)
		expect(SizeRules.largest(nil)).toBe(CreatureView.Sizes.Large)
		expect(SizeRules.largest("meadow_dragon")).toBe(CreatureView.Sizes.Large)
	end)

	it("reads a size that crossed the wire: one it does not know is normal", function()
		expect(SizeRules.read("Large")).toBe("Large")
		expect(SizeRules.read("Small")).toBe("Small")
		expect(SizeRules.read("Huge")).toBeNil()
		expect(SizeRules.read(nil)).toBeNil()
	end)

	it("throws for the weight of a species the game does not have", function()
		expect(function()
			SizeRules.weight("meadow_dragon", "Large")
		end).toThrow("meadow_dragon")
	end)
end)
