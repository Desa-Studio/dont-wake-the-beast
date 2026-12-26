--!strict
-- Tests for Vibration: the engine is given the curve of Config/Haptics, once per vibration. Nothing here
-- vibrates, and where there is no motor playing one is not an error.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Haptics = require(ReplicatedStorage.Shared.Config.Haptics)
local Vibration = require(ReplicatedStorage.Shared.Infra.Vibration)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("Vibration", function()
	it("gives the engine every point of each vibration", function()
		for name, vibration in Haptics.Vibrations do
			local effect = Vibration.effectOf(name)
			-- Reason: the types of the analyzer do not have this method of the engine yet.
			local keys = (effect :: any):GetWaveformKeys()

			expect(effect.Looped).toBe(false)
			expect(#keys).toBe(#vibration.Points)
			for index, point in vibration.Points do
				expect(keys[index].Time).toBeCloseTo(point.Ms, 1)
				expect(keys[index].Value).toBeCloseTo(point.Strength, 3)
			end
		end
	end)

	it("makes each one once and in the world", function()
		local effect = Vibration.effectOf("Ram")
		Vibration.play("Ram")
		Vibration.play("Awake")
		Vibration.play("Ram")

		expect(Vibration.effectOf("Ram")).toBe(effect)
		expect(effect:IsDescendantOf(workspace)).toBe(true)
	end)
end)
