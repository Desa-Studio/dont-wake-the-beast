--!strict
-- Tests for HazardRules: how much of the sleep bar each hazard of the way home takes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local loss = HazardRules.loss

describe("HazardRules.loss", function()
	it("loses 8 for a pothole, 12 for a rock, 20 for a ram and 5 for a jump", function()
		expect(loss("pothole", false, 0)).toBe(8)
		expect(loss("rock", false, 0)).toBe(12)
		expect(loss("ram", false, 0)).toBe(20)
		expect(loss("jump", false, 0)).toBe(5)
	end)

	it("loses twice as much while sprinting", function()
		expect(loss("pothole", true, 0)).toBe(16)
		expect(loss("jump", true, 0)).toBe(10)
	end)

	it("loses the same 8 to a mother, sprinting or not", function()
		expect(loss("guard", false, 0)).toBe(8)
		expect(loss("guard", true, 0)).toBe(8)
	end)

	it(
		"loses much less while a mother runs after them, whatever they trip on, but for her bite",
		function()
			expect(loss("pothole", true, 0, true)).toBeCloseTo(16 * Trip.ChasedBumps)
			expect(loss("ram", false, 0, true)).toBeCloseTo(20 * Trip.ChasedBumps)
			-- Sprinting over one costs less than being caught.
			expect(loss("pothole", true, 0, true) < loss("guard", true, 0, true)).toBe(true)
			expect(loss("guard", false, 0, true)).toBe(8)
		end
	)

	it("takes the reduction off, for Suspension", function()
		expect(loss("pothole", false, 0.1)).toBeCloseTo(7.2)
	end)

	it("throws on an unknown hazard", function()
		-- Reason: a caller outside the type checker can still pass any string.
		local unknown = ("puddle" :: any) :: TripTypes.Hazard
		expect(function()
			loss(unknown, false, 0)
		end).toThrow(`unknown hazard "puddle"`)
	end)
end)
