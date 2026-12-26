--!strict
-- Tests for what the reward of each new species and mutation does to the pace (spec 007, criterion
-- T4-C4): the first two rebirths stay in their windows and come forward by a twentieth at most.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the first two rebirths (plan of sprint 4), in seconds.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
local SEEDS = 5
-- A plot in the middle of the row and one at its end.
local PLOTS: { number } = { 1, 4 }
-- The most a rebirth may come forward.
local SHARE = 0.05
-- The whole game but for these rewards.
local NO_FINDS: SimState.World = table.clone(ProgressSim.FULL) :: any
(NO_FINDS :: any).finds = false

local function rebirthsOf(seed: number, plot: number, world: SimState.World?): { number }
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = plot,
		seconds = 3000,
		trainPerTrip = 30,
		world = world,
	}).events)
end

describe("ProgressSim with a reward for each new species", function()
	it("keeps the first two rebirths where they were", function()
		-- All the runs together: a trip more or less moves one of them by a tenth.
		local sum, sumWithout = { 0, 0 }, { 0, 0 }
		for seed = 1, SEEDS do
			for _, plot in PLOTS do
				local with, without = rebirthsOf(seed, plot), rebirthsOf(seed, plot, NO_FINDS)
				for index, window in WINDOWS do
					local at = with[index]
					local label = `seed {seed} plot {plot}: {at}`
					local isIn = at >= window[1] and at <= window[2]
					expect({ label, isIn }).toEqual({ label, true })
					sum[index] += at
					sumWithout[index] += without[index]
				end
			end
		end
		for index = 1, #WINDOWS do
			local label = `rebirth {index}: {sumWithout[index]} -> {sum[index]}`
			local isNear = sum[index] >= sumWithout[index] * (1 - SHARE)
			expect({ label, isNear }).toEqual({ label, true })
		end
	end)

	it("pays each species and mutation once", function()
		local seen: { [string]: boolean } = {}
		local events =
			ProgressSim.run({ seed = 1, plot = 4, seconds = 3000, trainPerTrip = 30 }).events
		for _, event in events do
			if event.kind == "find" then
				expect({ event.detail, seen[event.detail] == nil }).toEqual({ event.detail, true })
				seen[event.detail] = true
			end
		end
		expect(seen["meadow_common Normal"]).toBe(true)
	end)
end)
