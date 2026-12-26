--!strict
-- Tests for HapticRules and the vibrations of Config/Haptics (spec 013): when the heart beats, which of two
-- vibrations is felt, and that none is too weak to be felt or never stops.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Haptics = require(ReplicatedStorage.Shared.Config.Haptics)
local HapticRules = require(ReplicatedStorage.Shared.Rules.HapticRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("HapticRules.beatOf", function()
	it("counts the last seconds down, a beat each", function()
		local beats = {}
		for _, left in { 4, 3.2, 3, 2.5, 1.01, 1, 0.1 } do
			table.insert(beats, HapticRules.beatOf(left) or 0)
		end

		expect(beats).toEqual({ 4, 4, 3, 3, 2, 1, 1 })
	end)

	it("is quiet before them, once the beast is awake and for a bar that never empties", function()
		for _, left in { 4.01, 60, math.huge, 0, -3 } do
			expect(HapticRules.beatOf(left)).toBeNil()
		end
	end)
end)

describe("HapticRules.mayPlay", function()
	it("plays the first one", function()
		expect(HapticRules.mayPlay("Heartbeat", { at = {} }, 10)).toBe(true)
	end)

	it("waits for the gap of the same one", function()
		local felt = { last = "Stumble" :: "Stumble", at = { Stumble = 10 } }
		local gap = Haptics.Vibrations.Stumble.GapSeconds

		expect(HapticRules.mayPlay("Stumble", felt, 10 + gap - 0.01)).toBe(false)
		expect(HapticRules.mayPlay("Stumble", felt, 10 + gap)).toBe(true)
	end)

	it("lets only a stronger moment cut one short", function()
		local felt = { last = "Ram" :: "Ram", at = { Ram = 10 } }

		expect(HapticRules.mayPlay("Awake", felt, 10.1)).toBe(true)
		expect(HapticRules.mayPlay("Stumble", felt, 10.1)).toBe(false)
		expect(HapticRules.mayPlay("Stumble", felt, 10.01 + HapticRules.secondsOf("Ram"))).toBe(
			true
		)
	end)
end)

describe("Config/Haptics", function()
	it(
		"has every vibration start at once, go forward and end in silence within a second",
		function()
			for name, vibration in Haptics.Vibrations do
				local points = vibration.Points
				expect({ name = name, at = points[1].Ms }).toEqual({ name = name, at = 0 })
				expect(points[#points].Strength).toBe(0)
				expect(points[#points].Ms).toBeLessThan(1000)
				for index = 2, #points do
					expect(points[index].Ms).toBeGreaterThan(points[index - 1].Ms)
				end
			end
		end
	)

	it("asks for no strength that some devices do not feel", function()
		for _, vibration in Haptics.Vibrations do
			for _, point in vibration.Points do
				expect(point.Strength == 0 or (point.Strength >= 0.1 and point.Strength <= 1)).toBe(
					true
				)
			end
		end
	end)

	it("gives each one a rank of its own", function()
		local ranks = {}
		for name, vibration in Haptics.Vibrations do
			expect(ranks[vibration.Rank]).toBeNil()
			ranks[vibration.Rank] = name
		end
	end)
end)
