--!strict
-- Tests for the pace of the rebirths: an active player who trains after every trip rebirths for the
-- first time around minute 15 and for the second around minute 40, with Canyon and without it
-- (decisions D73 and D82, tasks R001-T056 and R001-T107). Final.spec tries more players and the ten
-- rebirths.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BalanceSim = require(ReplicatedStorage.Tests.balance.BalanceSim)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the plan (R001-T056): the first rebirth from minute 12 to 18, the second from 35
-- to 45; and the goal of the spec, the first upgrade within 3 minutes.
local FIRST_REBIRTH: { number } = { 720, 1080 }
local SECOND_REBIRTH: { number } = { 2100, 2700 }
local FIRST_UPGRADE_SECONDS = 180
-- The rebirths whose pace the plan sets without Canyon (D82).
local REBIRTHS_WITHOUT_CANYON = 6

local OPTIONS: ProgressSim.Options = { seed = 1, plot = 4, seconds = 10000, trainPerTrip = 30 }
-- The whole game of a player whose world lost Canyon.
local NO_CANYON: SimState.World = table.clone(ProgressSim.FULL) :: any
(NO_CANYON :: any).biomes = { "Meadow", "Swamp" }
-- The whole game but for the goals after the tutorial.
local NO_GOALS: SimState.World = table.clone(ProgressSim.FULL) :: any
(NO_GOALS :: any).goals = false
-- The whole game but for the nights of every five minutes, and the most they may take off a rebirth (spec
-- 007).
local NO_NIGHTS: SimState.World = table.clone(ProgressSim.FULL) :: any
(NO_NIGHTS :: any).nights = false
local NIGHTS_SHARE = 0.05
-- The most the goals may bring one of the first two rebirths forward, as a mean of ten games, and in one of them: the
-- nights are others with goals and without them, and one lucky beast moves a game a few points.
local GOALS_SHARE, GOALS_MOST = 0.07, 0.15

local function within(value: number?, window: { number }): boolean
	return value ~= nil and value >= window[1] and value <= window[2]
end
-- The goals that somebody who trains half a minute after each trip does before their first rebirth, at least.
local FIRST_GOALS = {
	"beasts5",
	"rare1",
	"speed300",
	"epic1",
	"upgrades3",
	"epic2",
	"stretch400",
	"epic3",
	"stretch500",
	"epic4",
}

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

describe("ProgressSim with the goals after the tutorial", function()
	-- The run of `seed` on `plot`, with `world`.
	local function run(seed: number, plot: number, world: SimState.World?): ProgressSim.Run
		return ProgressSim.run({
			seed = seed,
			plot = plot,
			seconds = 3000,
			trainPerTrip = 30,
			world = world,
		})
	end

	it("does the first ones before the first rebirth, a trip before each other", function()
		for seed = 1, 3 do
			local events, done = run(seed, 4).events, {}
			for _, event in events do
				if event.kind == "goal" then
					table.insert(done, event.detail)
				elseif event.kind == "rebirth" then
					break
				end
			end
			local first = table.move(done, 1, #FIRST_GOALS, 1, {})
			expect({ seed, first }).toEqual({ seed, FIRST_GOALS })
		end
	end)

	it("brings the first two rebirths forward by little", function()
		local sums, games = { 0, 0 }, 0
		for seed = 1, 5 do
			for _, plot in { 1, 4 } do
				games += 1
				local with = ProgressSim.rebirthsAt(run(seed, plot).events)
				local without = ProgressSim.rebirthsAt(run(seed, plot, NO_GOALS).events)
				for index = 1, 2 do
					local share = 1 - with[index] / without[index]
					sums[index] += share
					local label = `seed {seed} plot {plot}: {without[index]} -> {with[index]}`
					expect({ label, share <= GOALS_MOST }).toEqual({ label, true })
				end
			end
		end
		for index, sum in sums do
			expect({ index, sum / games <= GOALS_SHARE }).toEqual({ index, true })
		end
	end)
end)

describe("ProgressSim with the nights", function()
	it("takes home a stray of Swamp before it opens Swamp, and none without nights", function()
		local function early(world: SimState.World): number
			local options = { seed = 1, plot = 4, seconds = 1000, trainPerTrip = 30, world = world }
			local count = 0
			for _, event in ProgressSim.run(options).events do
				if event.kind == "biome" then
					break
				elseif event.kind == "delivered" and event.detail == "swamp_common Small" then
					count += 1
				end
			end
			return count
		end
		expect(early(ProgressSim.FULL) > 0).toBe(true)
		expect(early(NO_NIGHTS)).toBe(0)
	end)

	it(
		"brings the first two rebirths forward by a twentieth at most, all seeds together",
		function()
			local with, without = { 0, 0 }, { 0, 0 }
			for seed = 1, 6 do
				for _, plot in { 1, 4 } do
					local options = { seed = seed, plot = plot, seconds = 3000, trainPerTrip = 30 }
					local dark = ProgressSim.rebirthsAt(ProgressSim.run(options).events)
					options = table.clone(options) :: any
					(options :: any).world = NO_NIGHTS
					local plain = ProgressSim.rebirthsAt(ProgressSim.run(options).events)
					for index = 1, 2 do
						with[index] += dark[index]
						without[index] += plain[index]
					end
					expect({ within(dark[1], FIRST_REBIRTH), within(dark[2], SECOND_REBIRTH) }).toEqual({
						true,
						true,
					})
				end
			end
			for index = 1, 2 do
				local label = `rebirth {index}: {without[index] / 12} -> {with[index] / 12} s`
				local isNear = with[index] >= without[index] * (1 - NIGHTS_SHARE)
				expect(`{label}: {isNear}`).toBe(`{label}: true`)
			end
		end
	)
end)

describe("ProgressSim without Canyon", function()
	it("makes each of the first six rebirths take longer than the one before", function()
		local options =
			{ seed = 1, plot = 4, seconds = 20000, trainPerTrip = 30, world = NO_CANYON }
		local lengths = ProgressSim.lengthsOf(ProgressSim.run(options).events)
		expect(#lengths).toBeGreaterThanOrEqual(REBIRTHS_WITHOUT_CANYON)
		for index = 2, REBIRTHS_WITHOUT_CANYON do
			local length, before = lengths[index], lengths[index - 1]
			expect({ index, length, length > before }).toEqual({ index, length, true })
		end
	end)
end)
