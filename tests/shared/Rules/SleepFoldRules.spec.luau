--!strict
-- Tests for SleepFoldRules: of a full cart a phone shows the beasts in danger and sums the others up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SleepFoldRules = require(ReplicatedStorage.Shared.Rules.SleepFoldRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("SleepFoldRules.fold", function()
	it("sums up a cargo that sleeps, by its lowest", function()
		expect(SleepFoldRules.fold({ 90, 60, 75 }, 2)).toEqual({
			whole = {},
			rest = 3,
			restMeter = 60,
		})
	end)

	it("shows whole the restless and the awake ones, in the order of the cargo", function()
		expect(SleepFoldRules.fold({ 90, 25, 80, 0 }, 2)).toEqual({
			whole = { 2, 4 },
			rest = 2,
			restMeter = 80,
		})
	end)

	it("keeps the places for the lowest when there are more in danger", function()
		expect(SleepFoldRules.fold({ 28, 5, 12, 90 }, 2)).toEqual({
			whole = { 2, 3 },
			rest = 2,
			restMeter = 28,
		})
	end)

	it("leaves no rest when all of them show", function()
		expect(SleepFoldRules.fold({ 10, 20 }, 2)).toEqual({
			whole = { 1, 2 },
			rest = 0,
			restMeter = 0,
		})
	end)

	it("shows whole the one that has to, though it sleeps well or others are lower", function()
		expect(SleepFoldRules.fold({ 90, 31, 80 }, 2, 2)).toEqual({
			whole = { 2 },
			rest = 2,
			restMeter = 80,
		})
		expect(SleepFoldRules.fold({ 28, 5, 12, 90 }, 2, 1)).toEqual({
			whole = { 1, 2 },
			rest = 2,
			restMeter = 12,
		})
	end)
end)
