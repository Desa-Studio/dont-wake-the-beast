--!strict
-- Tests for what the falling star gives (spec 007, J4): the player who gets the beast of every star, always
-- of the species that pays the most, does its first two rebirths a little sooner and inside their windows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the first two rebirths (R001-T056), and the most a star may take off them on average.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
local MOST_SHARE = 0.05
local SEEDS = 6

local STARS: SimState.World = table.clone(ProgressSim.FULL) :: any
(STARS :: any).stars = true

local function rebirths(seed: number, world: SimState.World?): { number }
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = 4,
		seconds = 3000,
		trainPerTrip = 30,
		world = world,
	}).events)
end

describe("ProgressSim with every star", function()
	local with: { { number } }, without: { { number } } = {}, {}
	for seed = 1, SEEDS do
		with[seed], without[seed] = rebirths(seed, STARS), rebirths(seed)
	end

	it("keeps the first two rebirths in their windows", function()
		for seed, times in with do
			for index, window in WINDOWS do
				local at = times[index]
				local isIn = at ~= nil and at >= window[1] and at <= window[2]
				expect({ seed, index, at, isIn }).toEqual({ seed, index, at, true })
			end
		end
	end)

	it("brings them forward by a twentieth at most", function()
		for index in WINDOWS do
			local saved = 0
			for seed = 1, SEEDS do
				saved += (1 - with[seed][index] / without[seed][index]) / SEEDS
			end
			expect({ index, saved, saved <= MOST_SHARE }).toEqual({ index, saved, true })
		end
	end)

	it("does change something: the star is in the run", function()
		expect(with).never.toEqual(without)
	end)
end)
