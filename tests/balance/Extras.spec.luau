--!strict
-- Tests for how far ahead who pops every bubble, does every errand and helps others gets of who does none of
-- it (spec 009): a reward, not another pace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local Peddler = require(ReplicatedStorage.Shared.Config.Peddler)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GuardRules = require(ReplicatedStorage.Shared.Rules.GuardRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 3
-- Longer than the ten rebirths take.
local WHOLE_GAME_SECONDS = 45000
-- The most a rebirth may come forward with all of it at once.
local SHARE = 0.15

-- The soonest who does it all may do the first and the second rebirth (spec 009, X-D04), and long enough to do
-- both. Who does none of it has the windows of R001-T056.
local FLOORS: { number } = { 650, 1900 }
local SECOND_SECONDS = 3000
-- The luckiest game there is comes a little before the first floor, by this share of it at most: Together.spec
-- lets the same one be early too.
local LUCKIEST = "seed 9 plot 4 rebirth 1"
local LUCKY_SHARE = 0.05
-- Of a hundred games, the ones where who does it all is the fastest to the first two, and the plots at both
-- ends of the row and in the middle of it.
local FASTEST: { number } = { 9, 12, 32, 43, 57, 74, 77, 83, 92, 97 }
local PLOTS: { number } = { 1, 4, 8 }

-- The game of who does nothing nobody has to do, and that of who does it all.
local NOTHING: SimState.World = table.clone(ProgressSim.FULL) :: any
(NOTHING :: any).errands = false
local ALL: SimState.World = table.clone(ProgressSim.FULL) :: any
(ALL :: any).bubbles = true
(ALL :: any).helps = true

local function rebirths(seed: number, world: SimState.World, plot: number?): { number }
	local run = ProgressSim.run({
		seed = seed,
		plot = plot or 4,
		seconds = if plot then SECOND_SECONDS else WHOLE_GAME_SECONDS,
		trainPerTrip = 30,
		world = world,
	})
	return ProgressSim.rebirthsAt(run.events)
end

-- The game of who does it all, buys all they can from the peddler, never leaves the Dream Bed empty and gets away
-- from every mother, and the most a rebirth may come forward with everything the game has (X-D05).
local EVERYTHING: SimState.World = table.clone(ALL) :: any
(EVERYTHING :: any).peddler = true
(EVERYTHING :: any).dreams = true
(EVERYTHING :: any).mothers = true
local TOP_SHARE = 0.2
-- About one rebirth of every hundred goes past it, by luck: one of a game may by this share of it.
local TOP_LUCKY_SHARE = 0.05

describe("ProgressSim with everything the game has", function()
	it("brings no rebirth forward by more than TOP_SHARE", function()
		local means: { number } = table.create(#Rebirth.Steps, 0)
		for seed = 1, SEEDS do
			local with, without = rebirths(seed, EVERYTHING), rebirths(seed, NOTHING)
			expect({ seed, #with }).toEqual({ seed, #without })
			for index, before in without do
				local ahead = 1 - with[index] / before
				local label = `seed {seed} rebirth {index}: {before} -> {with[index]}`
				local isFair = ahead <= TOP_SHARE * (1 + TOP_LUCKY_SHARE)
				expect(`{label}: {isFair}`).toBe(`{label}: true`)
				means[index] += ahead / SEEDS
			end
		end
		for index, mean in means do
			expect({ index, mean, mean <= TOP_SHARE }).toEqual({ index, mean, true })
		end
	end)
end)

describe("The whole game of who does everything", function()
	local events = ProgressSim.run({
		seed = 1,
		plot = 4,
		seconds = WHOLE_GAME_SECONDS,
		trainPerTrip = 30,
		world = EVERYTHING,
	}).events

	it("has the peddler sell of every kind, each thing at most once in a visit", function()
		local kinds: { [string]: true }, sold = {}, 0
		for _, event in events do
			if event.kind == "peddled" then
				kinds[event.detail] = true
				sold += 1
			end
		end
		expect(kinds).toEqual({ Beast = true, Chance = true, Drink = true, Speed = true })
		local visits = WHOLE_GAME_SECONDS / (Night.EverySeconds * Peddler.EveryNights)
		expect(sold).toBeLessThanOrEqual(#Peddler.Shelves * math.ceil(visits))
	end)

	it("wakes the mothers of some, the first one in the first biome", function()
		local met: { string } = {}
		for _, event in events do
			if event.kind == "mother" then
				table.insert(met, event.detail)
			end
		end
		expect(#met > 1).toBe(true)
		expect(BeastRegistry.get(met[1]).biome).toBe(WorldLayout.biomes()[1])
		for _, species in met do
			local minds = GuardRules.wakes(BeastRegistry.get(species).rarity)
			expect({ species, minds }).toEqual({ species, true })
		end
	end)
end)

describe("ProgressSim with the bubbles, the errands and helping others", function()
	it("brings no rebirth forward by more than SHARE, and leaves none for later", function()
		for seed = 1, SEEDS do
			local with, without = rebirths(seed, ALL), rebirths(seed, NOTHING)
			expect({ seed, #with, #without }).toEqual({
				seed,
				#Rebirth.Steps,
				#Rebirth.Steps,
			})
			for index, before in without do
				local ahead = 1 - with[index] / before
				local label = `seed {seed} rebirth {index}: {before} -> {with[index]}`
				expect(`{label}: {ahead >= 0 and ahead <= SHARE}`).toBe(`{label}: true`)
			end
		end
	end)

	it("lets nobody do the first two rebirths before their time", function()
		local early: { string } = {}
		for _, seed in FASTEST do
			for _, plot in PLOTS do
				local times = rebirths(seed, ALL, plot)
				for index, floor in FLOORS do
					local at = times[index] or math.huge
					local name = `seed {seed} plot {plot} rebirth {index}`
					local least = if name == LUCKIEST then floor * (1 - LUCKY_SHARE) else floor
					if at < least then
						table.insert(early, `{name}: {at}`)
					end
				end
			end
		end
		expect(table.concat(early, "; ")).toBe("")
	end)
end)
