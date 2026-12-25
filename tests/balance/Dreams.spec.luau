--!strict
-- Tests for what the Dream Bed does to the pace (spec 010, P): a player who never leaves it empty gets to each rebirth
-- a bit sooner, and no more than a bit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 5
local PLOT = 4
local WHOLE_GAME_SECONDS = 45000
-- The most the whole way to a rebirth may change, as a share: what the spec allows.
local MOST = 0.05

local DREAMS: SimState.World = table.clone(ProgressSim.FULL) :: any
(DREAMS :: any).dreams = true

local function rebirthsOf(seed: number, world: SimState.World): { number }
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = PLOT,
		seconds = WHOLE_GAME_SECONDS,
		trainPerTrip = 30,
		world = world,
	}).events)
end

describe("The pace with the Dream Bed", function()
	-- One game is luck: a beast that is bigger changes the next trips. The mean of them is what the bed gives.
	it("brings each rebirth no more than 5 % closer", function()
		local shares: { number } = table.create(#Rebirth.Steps, 0)
		for seed = 1, SEEDS do
			local with, without = rebirthsOf(seed, DREAMS), rebirthsOf(seed, ProgressSim.FULL)
			expect({ seed, #with, #without }).toEqual({ seed, #Rebirth.Steps, #Rebirth.Steps })
			for index in Rebirth.Steps do
				shares[index] += with[index] / without[index] / SEEDS
			end
		end
		for index, share in shares do
			local isClose = math.abs(share - 1) <= MOST
			expect({ index, share, isClose }).toEqual({ index, share, true })
		end
		-- The bed is in the run: the last one, which waits for coins, comes sooner.
		expect(shares[#shares] < 1).toBe(true)
	end)
end)
