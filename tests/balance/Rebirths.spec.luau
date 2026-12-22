--!strict
-- Tests for the pace of the rebirths: an active player who trains after every trip rebirths for the
-- first time around minute 15 and for the second around minute 40, from any plot, and each rebirth
-- takes longer than the one before (decisions D73 and D82, tasks R001-T056 and R001-T107).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local BalanceSim = require(ReplicatedStorage.Tests.balance.BalanceSim)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the plan (R001-T056): the first rebirth from minute 12 to 18, the second from 35
-- to 45; and the goal of the spec, the first upgrade within 3 minutes.
local FIRST_REBIRTH: { number } = { 720, 1080 }
local SECOND_REBIRTH: { number } = { 2100, 2700 }
local FIRST_UPGRADE_SECONDS = 180
-- The rebirths whose pace the plan sets: every one with Canyon, the first six without it (D82).
local ALL_REBIRTHS = 10
local REBIRTHS_WITHOUT_CANYON = 6
-- The last rebirth that is longer than the one before whatever mutations the player rolls. The coins
-- of the tenth depend on them: with a lucky pen (2 of the seeds 1 to 25, the first one among them)
-- it is shorter than the ninth, so its pace is that of the median player (decision D108).
local STEADY_REBIRTHS = 9
-- An odd number of players, so that the median is one of them.
local SEEDS = 9
-- A plot in the middle of the row and the two at its ends, the farthest from the beasts.
local PLOTS: { number } = { 1, 4, 8 }

local OPTIONS: ProgressSim.Options = { seed = 1, plot = 4, seconds = 40000, trainPerTrip = 30 }
-- The same player in a world where Canyon was cut.
local NO_CANYON: ProgressSim.Options = {
	seed = 1,
	plot = 4,
	seconds = 20000,
	trainPerTrip = 30,
	world = { biomes = { "Meadow", "Swamp" }, carts = true, swaps = true },
}

local function within(value: number?, window: { number }): boolean
	return value ~= nil and value >= window[1] and value <= window[2]
end

-- How long each rebirth of `options` took, in order.
local function lengthsOf(options: ProgressSim.Options): { number }
	local lengths, last = {}, 0
	for _, at in ProgressSim.rebirthsAt(ProgressSim.run(options).events) do
		table.insert(lengths, at - last)
		last = at
	end
	return lengths
end

-- Expects each of the first `count` of `lengths` to be there and longer than the one before.
local function expectLonger(label: string, lengths: { number }, count: number)
	expect({ label, #lengths >= count }).toEqual({ label, true })
	for index = 2, count do
		local length, before = lengths[index], lengths[index - 1]
		expect({ label, index, length, length > before }).toEqual({ label, index, length, true })
	end
end

-- The lengths of the rebirths of the players of seeds 1 to SEEDS, on plot 4.
local function lengthsBySeed(): { { number } }
	local all = {}
	for seed = 1, SEEDS do
		table.insert(all, lengthsOf({ seed = seed, plot = 4, seconds = 40000, trainPerTrip = 30 }))
	end
	return all
end

-- The median over the players of `all` of the length of rebirth `index`.
local function medianLength(all: { { number } }, index: number): number
	local values = {}
	for _, lengths in all do
		table.insert(values, lengths[index])
	end
	table.sort(values)
	return values[(#values + 1) / 2]
end

describe("ProgressSim", function()
	it("rebirths for the first time between minute 12 and 18", function()
		local at = ProgressSim.rebirthsAt(ProgressSim.run(OPTIONS).events)[1]
		expect({ at = at, within = within(at, FIRST_REBIRTH) }).toEqual({ at = at, within = true })
	end)

	it("rebirths for the second time between minute 35 and 45", function()
		local at = ProgressSim.rebirthsAt(ProgressSim.run(OPTIONS).events)[2]
		expect({ at = at, within = within(at, SECOND_REBIRTH) }).toEqual({ at = at, within = true })
	end)

	it("still buys the first upgrade before 180 s while training", function()
		local at = BalanceSim.firstPurchaseAt(ProgressSim.run(OPTIONS).events)
		expect(at).never.toBeNil()
		expect(at :: number).toBeLessThan(FIRST_UPGRADE_SECONDS)
	end)

	it("never has a negative balance", function()
		local events = ProgressSim.run(OPTIONS).events
		expect(#events).toBeGreaterThan(0)
		for _, event in events do
			expect({ event.at, event.coins >= 0 }).toEqual({ event.at, true })
		end
	end)

	it("gives the same events for the same seed", function()
		expect(ProgressSim.run(OPTIONS)).toEqual(ProgressSim.run(OPTIONS))
	end)
end)

describe("ProgressSim pace", function()
	it("holds both windows from plots 1, 4 and 8", function()
		for _, plot in PLOTS do
			local options =
				{ seed = 1, plot = plot, seconds = SECOND_REBIRTH[2], trainPerTrip = 30 }
			local times = ProgressSim.rebirthsAt(ProgressSim.run(options).events)
			local first, second = within(times[1], FIRST_REBIRTH), within(times[2], SECOND_REBIRTH)
			expect({ plot, times, first, second }).toEqual({ plot, times, true, true })
		end
	end)

	it("makes each rebirth take longer than the one before", function()
		local all, medians = lengthsBySeed(), {}
		for seed, lengths in all do
			expectLonger(
				`seed {seed}`,
				lengths,
				if Biomes.Canyon then STEADY_REBIRTHS else REBIRTHS_WITHOUT_CANYON
			)
		end
		for index = 1, if Biomes.Canyon then ALL_REBIRTHS else REBIRTHS_WITHOUT_CANYON do
			table.insert(medians, medianLength(all, index))
		end
		expectLonger("median", medians, #medians)
	end)

	it("makes each of the first six take longer without Canyon", function()
		expectLonger("no Canyon", lengthsOf(NO_CANYON), REBIRTHS_WITHOUT_CANYON)
	end)
end)
