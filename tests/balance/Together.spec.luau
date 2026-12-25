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

-- The events of a player with everything, but for the piece `without`.
local function eventsOf(
	seed: number,
	plot: number,
	giants: number,
	without: string?
): { ProgressSim.Event }
	local world = table.clone(ProgressSim.FULL) :: any
	world.stars, world.close, world.giants = true, true, giants
	if without then
		world[without] = false
	end
	return ProgressSim.run({
		seed = seed,
		plot = plot,
		seconds = 3000,
		trainPerTrip = 30,
		world = world :: SimState.World,
	}).events
end

-- How a rebirth at `at` does in `window`: inside, near one of its edges or out.
local function placeOf(at: number?, window: { number }): "in" | "near" | "out"
	if at and at >= window[1] and at <= window[2] then
		return "in"
	end
	local isNear = at and at >= window[1] * (1 - OUT_SHARE) and at <= window[2] * (1 + OUT_SHARE)
	return if isNear then "near" else "out"
end

-- The games that miss any of the windows when the first giant wakes up at `giants`, and whether all of them
-- stay near.
local function missesOf(giants: number): ({ string }, boolean)
	local misses, areNear = {}, true
	for seed = 1, SEEDS do
		for _, plot in PLOTS do
			local times = ProgressSim.rebirthsAt(eventsOf(seed, plot, giants))
			local first, second = placeOf(times[1], WINDOWS[1]), placeOf(times[2], WINDOWS[2])
			if first ~= "in" or second ~= "in" then
				table.insert(misses, `seed {seed} plot {plot}: {times[1]} s, {times[2]} s`)
				areNear = areNear and first ~= "out" and second ~= "out"
			end
		end
	end
	return misses, areNear
end

describe("ProgressSim with all that pays at once", function()
	for _, giants in GIANTS do
		it(`keeps both windows when the first giant wakes up at {giants} s`, function()
			local misses, areNear = missesOf(giants)
			expect({ misses, #misses <= MOST_OUT, areNear }).toEqual({ misses, true, true })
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

	it("notices each of those that leave no event of their own", function()
		local all = eventsOf(1, 4, 60)
		for _, piece in { "stars", "close", "nights" } do
			expect(eventsOf(1, 4, 60, piece)).never.toEqual(all)
		end
	end)
end)
