--!strict
-- Tests for MovementRules: how Speed and weight become a walking speed, and the indicator that
-- tells a player whether a beast reaches home asleep.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beasts = require(ReplicatedStorage.Shared.Config.Beasts)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Digits a factor built from decimal shares has to match.
local DIGITS = 10

local function pace(
	speed: number,
	weight: number,
	sprinting: boolean,
	restless: boolean
): MovementRules.Pace
	return { speed = speed, weight = weight, sprinting = sprinting, restless = restless }
end

describe("MovementRules.walkSpeed", function()
	it("walks at the base speed at Speed 0", function()
		expect(MovementRules.walkSpeed(0)).toBe(16)
	end)

	it("walks twice as fast at Speed 2000 and grows on the way", function()
		expect(MovementRules.walkSpeed(2000)).toBe(32)
		expect(MovementRules.walkSpeed(1000) < MovementRules.walkSpeed(2000)).toBe(true)
	end)

	it("never reaches three times the base speed", function()
		local fastest = MovementRules.walkSpeed(1e6)

		expect(fastest > 47.9).toBe(true)
		expect(fastest < 48).toBe(true)
	end)
end)

describe("MovementRules.loadFactor", function()
	it("slows a new player carrying a Common of Meadow by 10 % at most", function()
		local checked = 0
		for _, species in Beasts do
			if species.biome == "Meadow" and species.rarity == "Common" then
				checked += 1
				expect(
					MovementRules.loadFactor(0, species.weight) >= 1 - Movement.CommonMeadowMaxSlow
				).toBe(true)
			end
		end
		expect(checked > 0).toBe(true)
	end)

	it("never slows below 35 %", function()
		expect(MovementRules.loadFactor(0, 1000)).toBe(0.35)
	end)

	it("carries more with more Speed", function()
		expect(MovementRules.loadFactor(0, 40)).toBeCloseTo(0.6, DIGITS)
		expect(MovementRules.loadFactor(1000, 40)).toBeCloseTo(0.8, DIGITS)
	end)
end)

describe("MovementRules.walkFactor", function()
	it("multiplies by 1.4 while sprinting and takes 15 % off while restless", function()
		expect(MovementRules.walkFactor(pace(0, 0, true, false))).toBeCloseTo(1.4, DIGITS)
		expect(MovementRules.walkFactor(pace(0, 0, false, true))).toBeCloseTo(0.85, DIGITS)
	end)

	it("keeps the walk factor between 0.35 and 3", function()
		expect(MovementRules.walkFactor(pace(1e6, 0, true, false))).toBe(3)
		expect(MovementRules.walkFactor(pace(0, 1000, false, true))).toBe(0.35)
	end)
end)

describe("MovementRules.indicator", function()
	it("estimates the Sleep left on arrival", function()
		expect(MovementRules.estimateSleep(0, 8, 1.8, 200)).toBeCloseTo(75.54, 2)
	end)

	it("is reach above 30, tight above 0 and heavy otherwise", function()
		expect(MovementRules.indicator(0, 8, 1.8, 200)).toBe("reach")
		expect(MovementRules.indicator(0, 35, 2.4, 340)).toBe("tight")
		expect(MovementRules.indicator(0, 70, 3.0, 420)).toBe("heavy")
	end)

	it("turns a heavy beast into a lighter mark with more Speed (E13)", function()
		expect(MovementRules.indicator(0, 70, 3.0, 420)).toBe("heavy")
		expect(MovementRules.indicator(20000, 70, 3.0, 420)).toBe("reach")
	end)
end)
