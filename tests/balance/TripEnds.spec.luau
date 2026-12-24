--!strict
-- Tests for what the end of a trip gives (spec 007, J2): the Speed that comforts a loss and the coins of
-- arriving just in time neither hurry the rebirths nor are worth looking for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local TripEnd = require(ReplicatedStorage.Shared.Config.TripEnd)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local TripEndRules = require(ReplicatedStorage.Shared.Rules.TripEndRules)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the first two rebirths, in seconds, and the most that they may come forward.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
local SHARE = 0.05
local SECONDS = 3000
-- The players of an average.
local SEEDS = 10
local PLOTS: { number } = { 1, 4 }

type Change = { read [string]: any }

-- The whole game with the fields of `change`.
local function worldWith(change: Change): SimState.World
	local world = table.clone(ProgressSim.FULL) :: any
	for name, value in change do
		world[name] = value
	end
	return world
end

-- When the player of `seed` on `plot` does its rebirths in the game with `change`.
local function rebirths(seed: number, plot: number, change: Change): { number }
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = plot,
		seconds = SECONDS,
		trainPerTrip = 30,
		world = worldWith(change),
	}).events)
end

-- Expects the first two rebirths to come at most SHARE sooner with `change` than with `before`, on average:
-- one game alone moves more than that with the night it meets.
local function expectNear(before: Change, change: Change)
	local saved = { 0, 0 }
	for seed = 1, SEEDS do
		for _, plot in PLOTS do
			local without, with = rebirths(seed, plot, before), rebirths(seed, plot, change)
			for index = 1, 2 do
				saved[index] += (1 - with[index] / without[index]) / (SEEDS * #PLOTS)
			end
		end
	end
	for index, share in saved do
		expect({ index, share, share <= SHARE }).toEqual({ index, share, true })
	end
end

describe("Arriving just in time", function()
	it("on every trip brings the rebirths forward by a twentieth at most", function()
		expectNear({}, { close = true })
	end)

	it("on every trip keeps the first two rebirths in their windows", function()
		local at = rebirths(1, 4, { close = true })
		for index, window in WINDOWS do
			local isIn = at[index] >= window[1] and at[index] <= window[2]
			expect({ index, at[index], isIn }).toEqual({ index, at[index], true })
		end
	end)
end)

describe("The comfort of a loss", function()
	it("makes up for a little of what losing one trip in four costs", function()
		expectNear({ losesEvery = 4 }, { losesEvery = 4, comforts = true })
		-- And does something: the player who gets it is never later, and once sooner.
		local gained = 0
		for seed = 1, 3 do
			local without = rebirths(seed, 4, { losesEvery = 4 })
			local with = rebirths(seed, 4, { losesEvery = 4, comforts = true })
			gained += without[2] - with[2]
		end
		expect(gained).toBeGreaterThan(0)
	end)

	it("never makes losing better than not losing", function()
		for seed = 1, 3 do
			local whole = rebirths(seed, 4, {})
			local lossy = rebirths(seed, 4, { losesEvery = 2, comforts = true })
			local label = `seed {seed}: {whole[1]} -> {lossy[1]}`
			expect({ label, lossy[1] > whole[1] }).toEqual({ label, true })
		end
	end)

	it("gives a player who loses on purpose a sixth of their treadmill at most", function()
		for level = 0, #Treadmill.Levels - 1 do
			local trained = TreadmillRules.gainPerSecond(level, 1, false, false)
				* TripEnd.ComfortAgainSeconds
			local isLittle = TripEndRules.comfort(level) <= trained / 6
			expect({ level, isLittle }).toEqual({ level, true })
		end
	end)
end)
