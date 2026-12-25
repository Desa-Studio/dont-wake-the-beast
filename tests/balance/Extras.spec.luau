--!strict
-- Tests for how far ahead who pops every bubble, does every errand and helps others gets of who does none of
-- it (spec 009): a reward, not another pace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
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

-- The game of who does nothing nobody has to do, and that of who does it all.
local NOTHING: SimState.World = table.clone(ProgressSim.FULL) :: any
(NOTHING :: any).errands = false
local ALL: SimState.World = table.clone(ProgressSim.FULL) :: any
(ALL :: any).bubbles = true
(ALL :: any).helps = true

local function rebirths(seed: number, world: SimState.World): { number }
	local run = ProgressSim.run({
		seed = seed,
		plot = 4,
		seconds = WHOLE_GAME_SECONDS,
		trainPerTrip = 30,
		world = world,
	})
	return ProgressSim.rebirthsAt(run.events)
end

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
end)
