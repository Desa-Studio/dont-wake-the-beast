--!strict
-- Tests for what the giants give (spec 007, G1): the player who calms every one, alone and from the first,
-- does its first two rebirths inside their windows, and on average a twentieth sooner at most, whenever
-- they come. The run counts the coins and the minute it takes, not the minute of deep sleep after it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the first two rebirths (R001-T056), and the most a giant may take off them on average.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
local MOST_SHARE = 0.05
local SEEDS = 4
-- When the first one wakes up, after the player came in: any time of their half hour.
local FIRST: { number } = { 60, 300, 600, 840, 1200, 1700 }

local function rebirths(seed: number, first: number?): { number }
	local world = table.clone(ProgressSim.FULL) :: any
	world.giants = first
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = 4,
		seconds = 3000,
		trainPerTrip = 30,
		world = world :: SimState.World,
	}).events)
end

describe("ProgressSim with every giant", function()
	local without: { { number } } = {}
	for seed = 1, SEEDS do
		without[seed] = rebirths(seed)
	end

	for _, first in FIRST do
		it(`keeps the pace when the first one wakes up at {first} s`, function()
			local saved = { 0, 0 }
			for seed = 1, SEEDS do
				local with = rebirths(seed, first)
				for index, window in WINDOWS do
					local at = with[index]
					local isIn = at ~= nil and at >= window[1] and at <= window[2]
					expect({ seed, index, at, isIn }).toEqual({ seed, index, at, true })
					saved[index] += (1 - at / without[seed][index]) / SEEDS
				end
			end
			for index, share in saved do
				expect({ index, share, share <= MOST_SHARE }).toEqual({ index, share, true })
			end
		end)
	end

	it("does change something: the giants are in the run", function()
		expect(rebirths(1, 300)).never.toEqual(without[1])
	end)
end)
