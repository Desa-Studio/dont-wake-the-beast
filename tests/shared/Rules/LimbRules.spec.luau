--!strict
-- Tests for LimbRules: an arm puts its hand where it is told, whatever avatar it belongs to.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LimbRules = require(ReplicatedStorage.Shared.Rules.LimbRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The arm of a slim R15 avatar, whose shoulder joint is on the inner side of the arm, and an R6 one.
local SLIM = { upper = Vector3.new(-0.22, -0.83, 0), lower = Vector3.new(0, -0.8, 0) }
local STIFF = { upper = Vector3.new(-0.5, -1.5, 0), lower = nil }
local BACK = Vector3.new(0, -0.3, 1)

local function handOf(arm: LimbRules.Arm, reach: LimbRules.Reach): Vector3
	local lower = arm.lower
	local held = if lower then arm.upper + reach.elbow * lower else arm.upper
	return reach.shoulder * held
end

describe("LimbRules.reach", function()
	it("puts the hand of a jointed arm at a place within its reach", function()
		for _, target in
			{
				Vector3.new(-0.5, -1, 0.6),
				Vector3.new(-0.3, -0.9, -1),
				Vector3.new(0.4, -0.3, -1),
				Vector3.new(-0.2, -1.5, 0),
			}
		do
			local hand = handOf(SLIM, LimbRules.reach(SLIM, target, BACK))

			expect((hand - target).Magnitude).toBeLessThan(1e-3)
		end
	end)

	it("points a jointed arm at a place too far for it", function()
		local target = Vector3.new(-2, -3, 2)

		local hand = handOf(SLIM, LimbRules.reach(SLIM, target, BACK))

		expect(hand.Unit:Dot(target.Unit)).toBeCloseTo(1, 4)
		expect(hand.Magnitude).toBeGreaterThan(1.6)
	end)

	it("points an arm of one piece at the place", function()
		local target = Vector3.new(-1, -1, -2)

		local hand = handOf(STIFF, LimbRules.reach(STIFF, target, BACK))

		expect(hand.Unit:Dot(target.Unit)).toBeCloseTo(1, 4)
	end)

	it("bends the elbow to the back", function()
		local target = Vector3.new(-0.2, -1, -0.4)

		local reach = LimbRules.reach(SLIM, target, BACK)

		local elbow = reach.shoulder * SLIM.upper
		expect(elbow.Z).toBeGreaterThan(target.Z / 2)
	end)

	it("leaves the arm alone for a place on its own shoulder", function()
		expect(LimbRules.reach(SLIM, Vector3.zero, BACK).shoulder).toBe(CFrame.identity)
	end)
end)

describe("LimbRules.depth", function()
	it("is the whole leg while it hangs, and less once it bends", function()
		local legs = { thigh = 0.8, shin = 1.1 }

		expect(LimbRules.depth(legs, 0, 0)).toBeCloseTo(1.9, 5)
		expect(LimbRules.depth(legs, math.rad(90), math.rad(-90))).toBeCloseTo(1.1, 5)
	end)
end)
