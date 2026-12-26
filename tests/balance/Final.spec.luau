--!strict
-- Tests for the final balance, with everything on: sizes, collection rewards, biomes and carts. The
-- pace of the spec holds for a player who trains 30 s per trip, a reward brings the next rebirth
-- closer and never skips it, and neither does a pack of coins (decisions D96, D105 and D117, task
-- R001-T089).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local BalanceSim = require(ReplicatedStorage.Tests.balance.BalanceSim)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The goal of the spec, and the windows of the first two rebirths (plan of sprint 4).
local FIRST_UPGRADE_SECONDS = 180
local FIRST_REBIRTH: { number } = { 720, 1080 }
local SECOND_REBIRTH: { number } = { 2100, 2700 }
local SEEDS = 5
-- A plot in the middle of the row and the two at its ends, the farthest from the beasts.
local PLOTS: { number } = { 1, 4, 8 }
-- The plot of the games that are played whole, unless a test asks for another.
local MIDDLE_PLOT = 4
-- The games that try the ten rebirths: the first five seeds; 19, whose pen has so much luck with its
-- mutations that the tenth rebirth used to be shorter than the ninth (decision D108); and 48 from the
-- first plot, with the longest ninth of the hundred games of docs/balance.md: the only one whose
-- tenth is shorter with 1,200,000 of Speed (decision D117).
type Game = { read seed: number, read plot: number }
local PACE_GAMES: { Game } = {
	{ seed = 1, plot = MIDDLE_PLOT },
	{ seed = 2, plot = MIDDLE_PLOT },
	{ seed = 3, plot = MIDDLE_PLOT },
	{ seed = 4, plot = MIDDLE_PLOT },
	{ seed = 5, plot = MIDDLE_PLOT },
	{ seed = 19, plot = MIDDLE_PLOT },
	{ seed = 48, plot = 1 },
}
-- Longer than the ten rebirths take.
local WHOLE_GAME_SECONDS = 45000
-- The players who do the ten rebirths twice, with rewards and without them.
local REWARD_SEEDS = 3
-- The least a rebirth takes with a reward, as a share of what it takes without it.
local LEAST_WITH_REWARD = 0.9
-- And of one game alone, where chance counts too.
local LEAST_IN_ONE_GAME = 0.85

-- The whole game but the rewards: the player still goes for its collection.
local NO_REWARDS: SimState.World = table.clone(ProgressSim.FULL) :: any
(NO_REWARDS :: any).rewards = false

local function within(value: number?, window: { number }): boolean
	return value ~= nil and value >= window[1] and value <= window[2]
end

-- The ten rebirths of a player of 30 s of treadmill per trip on `plot`.
local function play(seed: number, plot: number, world: SimState.World?): ProgressSim.Run
	return ProgressSim.run({
		seed = seed,
		plot = plot,
		seconds = WHOLE_GAME_SECONDS,
		trainPerTrip = 30,
		world = world,
	})
end

-- The whole games on MIDDLE_PLOT played so far, by seed: several tests read the same ones, and each takes a while.
local played: { [number]: ProgressSim.Run } = {}

local function wholeGame(seed: number): ProgressSim.Run
	played[seed] = played[seed] or play(seed, MIDDLE_PLOT)
	return played[seed]
end

-- Calls `check` with the events of the first 45 minutes of every seed on every plot.
local function forEachStart(check: (label: string, events: { ProgressSim.Event }) -> ())
	for seed = 1, SEEDS do
		for _, plot in PLOTS do
			local options =
				{ seed = seed, plot = plot, seconds = SECOND_REBIRTH[2], trainPerTrip = 30 }
			check(`seed {seed}, plot {plot}`, ProgressSim.run(options).events)
		end
	end
end

describe("The final pace", function()
	it("gives the first upgrade before 180 s", function()
		forEachStart(function(label, events)
			local at = BalanceSim.firstPurchaseAt(events)
			local inTime = at ~= nil and at < FIRST_UPGRADE_SECONDS
			expect({ label, at, inTime }).toEqual({ label, at, true })
		end)
	end)

	it("holds the windows of the first two rebirths", function()
		forEachStart(function(label, events)
			local times = ProgressSim.rebirthsAt(events)
			local first, second = within(times[1], FIRST_REBIRTH), within(times[2], SECOND_REBIRTH)
			expect({ label, times, first, second }).toEqual({ label, times, true, true })
		end)
	end)

	it("makes each of the ten rebirths take longer than the one before", function()
		for _, game in PACE_GAMES do
			local seed, isKnown = game.seed, game.plot == MIDDLE_PLOT
			local run = if isKnown then wholeGame(seed) else play(seed, game.plot)
			local lengths = ProgressSim.lengthsOf(run.events)
			expect({ seed, #lengths }).toEqual({ seed, #Rebirth.Steps })
			for index = 2, #lengths do
				local length, before = lengths[index], lengths[index - 1]
				expect({ seed, index, before, length, length > before }).toEqual({
					seed,
					index,
					before,
					length,
					true,
				})
			end
		end
	end)
end)

describe("The final prices", function()
	it("lets no reward shorten a rebirth by more than 10 %", function()
		-- All the games together: a reward changes which beasts one finds, and by that alone a rebirth of one game
		-- comes up to 11 % sooner or later (24 of them: 1 % on average, spec 015).
		local with, without = table.create(#Rebirth.Steps, 0), table.create(#Rebirth.Steps, 0)
		local shares: { { number } } = {}
		for seed = 1, REWARD_SEEDS do
			local run = wholeGame(seed)
			expect({ seed, run.rewardAt.Canyon ~= nil }).toEqual({ seed, true })
			local lengths = ProgressSim.lengthsOf(run.events)
			local bare = ProgressSim.lengthsOf(play(seed, MIDDLE_PLOT, NO_REWARDS).events)
			for index, length in lengths do
				with[index] += length
				without[index] += bare[index]
				table.insert(shares, { seed, index, length / bare[index] })
			end
		end
		for _, share in shares do
			expect({ share, share[3] >= LEAST_IN_ONE_GAME }).toEqual({ share, true })
		end
		for index in Rebirth.Steps do
			local share = with[index] / without[index]
			expect({ index, share, share >= LEAST_WITH_REWARD }).toEqual({ index, share, true })
		end
	end)
end)

describe("The final packs", function()
	it("lets no pack pay more than the next rebirth, nor a leftover more than a bag", function()
		-- What the passes multiply the pen by: the richest player who can buy a pack.
		local passes = ShopRules.coinsMultiplier(true, true)
		for seed = 1, SEEDS do
			local rates = wholeGame(seed).rates
			expect({ seed, #rates }).toEqual({ seed, #Rebirth.Steps })
			for index, rate in rates do
				local rebirths, price = index - 1, Rebirth.Steps[index].Coins
				for pack in Shop.Packs do
					-- Reason: the packs are read by their names.
					local paid = ShopRules.packCoins(pack :: any, rate * passes, rebirths)
					expect({ pack, index, paid, paid <= price }).toEqual({ pack, index, paid, true })
				end
				local bag = ShopRules.packCoins("CoinsSmall", rate * passes, rebirths)
				for key in Shop.Products do
					-- Reason: the products are read by their names.
					local leftover = ShopRules.unusedCoins(key :: any, rate * passes, rebirths)
					expect({ key, index, leftover, leftover <= bag }).toEqual({
						key,
						index,
						leftover,
						true,
					})
				end
			end
		end
	end)
end)
