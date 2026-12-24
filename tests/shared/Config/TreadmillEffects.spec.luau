--!strict
-- Tests for Config/TreadmillEffects: each level lets out more than the one before, within what eight of
-- them at once may cost, and the moment of a new treadmill is short.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TreadmillEffects = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local TreadmillLooks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local TreadmillModels = require(ReplicatedStorage.Shared.Config.TreadmillModels)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The most particles a treadmill may have in the air at once, and how many more than the level before.
local MOST_ALIVE = 45
local MOST_MORE = 10
-- How much light may fall on the face of a beast, as its eye sees it: the stag, at 0.78, still reads and
-- the dragon, at 1.26, was burnt.
local MOST_GLARE = 0.8

-- How many particles of `level` are in the air at once, at most.
local function alive(level: number): number
	local total = 0
	for _, emitter in TreadmillEffects.Levels[level + 1].Emitters do
		total += emitter.Look.Rate * emitter.Look.Lifetime.Max
	end
	return total
end

describe("TreadmillEffects", function()
	it("has one entry per level, each richer than the one before by a little", function()
		expect(#TreadmillEffects.Levels).toBe(#TreadmillLooks.Levels)
		for level = 1, #TreadmillEffects.Levels - 1 do
			local more = alive(level) - alive(level - 1)
			expect(more).toBeGreaterThan(0)
			expect(more).toBeLessThanOrEqual(MOST_MORE)
		end
		expect(alive(#TreadmillEffects.Levels - 1)).toBeLessThanOrEqual(MOST_ALIVE)
	end)

	it("never lights a face so much that it burns", function()
		for index, level in TreadmillEffects.Levels do
			local model = assert(TreadmillModels[index - 1], `level {index - 1} has no model`)
			local color = model.Accent
			local seen = 0.2126 * color.R + 0.7152 * color.G + 0.0722 * color.B
			expect(level.Light * seen).toBeLessThanOrEqual(MOST_GLARE)
		end
	end)

	it("puts a new treadmill up in less than two seconds", function()
		expect(TreadmillEffects.GrowSeconds).toBeLessThan(TreadmillEffects.MountSeconds)
		expect(TreadmillEffects.MountSeconds).toBeLessThan(2)
	end)

	it("never shows more than two numbers of Speed at once", function()
		local numbers = TreadmillEffects.Numbers
		expect(numbers.Seconds).toBeLessThanOrEqual(2 * numbers.Every)
	end)
end)
