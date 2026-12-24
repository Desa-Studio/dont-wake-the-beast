--!strict
-- Tests for TreadmillRules: how much Speed a player gains per second and their Speed while they
-- train, as a function of time (decisions D71 and D72).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("TreadmillRules.gainPerSecond", function()
	it("gains 5 a second at level 0 and 60 at level 6", function()
		expect(TreadmillRules.gainPerSecond(0, 1, false, false)).toBe(5)
		expect(TreadmillRules.gainPerSecond(6, 1, false, false)).toBe(60)
	end)

	it("multiplies by the ladder step, by 1.1 with VIP and by 2 with the drink", function()
		expect(TreadmillRules.gainPerSecond(0, 4, false, false)).toBe(20)
		expect(TreadmillRules.gainPerSecond(3, 2, true, true)).toBeCloseTo(79.2)
		-- The most there is: the last level at x256 with VIP and the drink.
		expect(TreadmillRules.gainPerSecond(10, 256, true, true)).toBeCloseTo(168960)
	end)

	it("refuses a ladder step that the shop does not sell", function()
		for _, ladder in { 0, 3, 512 } do
			expect(function()
				TreadmillRules.gainPerSecond(0, ladder, false, false)
			end).toThrow("ladder")
		end
	end)

	it("refuses a level without a row", function()
		for _, level in { -1, 1.5, #Treadmill.Levels } do
			expect(function()
				TreadmillRules.gainPerSecond(level, 1, false, false)
			end).toThrow("level")
			expect(function()
				TreadmillRules.drinkPrice(level)
			end).toThrow("level")
		end
	end)
end)

describe("TreadmillRules.speedAt", function()
	it("adds rate per second since the last credit", function()
		local training = { speed = 100, at = 10, rate = 5, boostedUntil = 0 }

		expect(TreadmillRules.speedAt(training, 20)).toBe(150)
	end)

	it("doubles the gain until the drink runs out, also inside a second", function()
		expect(TreadmillRules.speedAt({ speed = 100, at = 10, rate = 5, boostedUntil = 15 }, 20)).toBe(
			175
		)
		expect(TreadmillRules.speedAt({ speed = 0, at = 0, rate = 5, boostedUntil = 100 }, 30)).toBe(
			300
		)
		expect(TreadmillRules.speedAt({ speed = 0, at = 0, rate = 5, boostedUntil = 10 }, 20)).toBe(
			150
		)
		expect(TreadmillRules.speedAt({ speed = 0, at = 0, rate = 5, boostedUntil = 0.5 }, 1)).toBe(
			7.5
		)
	end)

	it("never gives less than the speed it started from", function()
		local training = { speed = 100, at = 10, rate = 5, boostedUntil = 15 }

		expect(TreadmillRules.speedAt(training, 4)).toBe(100)
		expect(TreadmillRules.speedAt(training, 10)).toBe(100)
	end)
end)

describe("TreadmillRules drink", function()
	it("extends a running drink from its end and a new one from now", function()
		expect(TreadmillRules.extendDrink(0, 1000)).toBe(1300)
		expect(TreadmillRules.extendDrink(1200, 1000)).toBe(1500)
	end)

	it("prices the drink by the level of the treadmill", function()
		expect(TreadmillRules.drinkPrice(0)).toBe(2000)
		expect(TreadmillRules.drinkPrice(6)).toBe(2500000)
	end)
end)
