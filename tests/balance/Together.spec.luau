--!strict
-- Tests for all that pays at once (spec 007): the rewards and the finds of the collection, the goals, a beast
-- from every star, every giant calmed alone and a trip that always gets home by a hair. Each one was measured
-- on its own; the player who gets the most of them all still does its first two rebirths in their windows,
-- but for one of the twenty games, a little (decision J3-D17).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the first two rebirths (R001-T056), in seconds.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
local SEEDS = 10
-- A plot in the middle of the row and one at its end.
local PLOTS: { number } = { 1, 4 }
-- The games that may miss a window, and by how much of its edge. Seed 9 on plot 4 already did its first
-- rebirth at 707 s before any of these rewards.
local MOST_OUT = 1
local OUT_SHARE = 0.05
-- When the first giant wakes up: before the first rebirth, near it and after it.
local GIANTS: { number } = { 60, 600, 1200 }

local function eventsOf(seed: number, plot: number, giants: number): { ProgressSim.Event }
	local world = table.clone(ProgressSim.FULL) :: any
	world.stars, world.close, world.giants = true, true, giants
	return ProgressSim.run({
		seed = seed,
		plot = plot,
		seconds = 3000,
		trainPerTrip = 30,
		world = world :: SimState.World,
	}).events
end

-- The games whose rebirth `index` misses its window when the first giant wakes up at `giants`, and whether
-- each one misses it by OUT_SHARE of the edge at most.
local function missesOf(index: number, giants: number): ({ string }, boolean)
	local window, misses, areNear = WINDOWS[index], {}, true
	for seed = 1, SEEDS do
		for _, plot in PLOTS do
			local at = ProgressSim.rebirthsAt(eventsOf(seed, plot, giants))[index] or math.huge
			if at < window[1] or at > window[2] then
				table.insert(misses, `seed {seed} plot {plot}: {at} s`)
				areNear = areNear
					and at >= window[1] * (1 - OUT_SHARE)
					and at <= window[2] * (1 + OUT_SHARE)
			end
		end
	end
	return misses, areNear
end

describe("ProgressSim with all that pays at once", function()
	for _, giants in GIANTS do
		it(`keeps both windows when the first giant wakes up at {giants} s`, function()
			for index in WINDOWS do
				local misses, areNear = missesOf(index, giants)
				expect({ index, misses, #misses <= MOST_OUT, areNear }).toEqual({
					index,
					misses,
					true,
					true,
				})
			end
		end)
	end

	it("has them all in the run", function()
		local kinds: { [string]: boolean } = {}
		for _, event in eventsOf(1, 4, 60) do
			kinds[event.kind] = true
		end
		expect({ kinds.reward, kinds.find, kinds.goal, kinds.giant }).toEqual({
			true,
			true,
			true,
			true,
		})
	end)
end)
