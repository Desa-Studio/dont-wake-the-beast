--!strict
-- Tests for what the goals past the list do to the pace (spec 009): the big ones and the errands that come
-- round move no rebirth by more than a twentieth, and all of the first can be done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 3
-- Longer than the ten rebirths take.
local WHOLE_GAME_SECONDS = 45000
-- The most a rebirth may move.
local SHARE = 0.05
-- The game as it was: the goals end in Canyon.
local LIST_ONLY: SimState.World = table.clone(ProgressSim.FULL) :: any
(LIST_ONLY :: any).errands = false

local played: { [string]: ProgressSim.Run } = {}

-- The whole game of `seed`, with `world`; each is played once.
local function play(seed: number, world: SimState.World): ProgressSim.Run
	local key = `{seed} {world.errands}`
	played[key] = played[key]
		or ProgressSim.run({
			seed = seed,
			plot = 4,
			seconds = WHOLE_GAME_SECONDS,
			trainPerTrip = 30,
			world = world,
		})
	return played[key]
end

describe("ProgressSim with the goals past the list", function()
	it("brings each of the ten rebirths forward by a twentieth at most", function()
		for seed = 1, SEEDS do
			local with = ProgressSim.rebirthsAt(play(seed, ProgressSim.FULL).events)
			local without = ProgressSim.rebirthsAt(play(seed, LIST_ONLY).events)
			expect({ seed, #with, #without }).toEqual({
				seed,
				#Rebirth.Steps,
				#Rebirth.Steps,
			})
			for index, before in without do
				local change = with[index] / before - 1
				local label = `seed {seed} rebirth {index}: {before} -> {with[index]}`
				expect(`{label}: {math.abs(change) <= SHARE}`).toBe(`{label}: true`)
			end
		end
	end)

	it("pays every big goal but those that wait for luck", function()
		local left: { [string]: boolean } = {}
		for _, goal in Goals.Big do
			-- Those between two of the list are over at the first rebirth, done or not.
			left[goal.Id] = goal.After == nil or nil
		end
		for _, event in play(1, ProgressSim.FULL).events do
			if event.kind == "goal" then
				left[event.detail] = nil
			end
		end
		-- The simulated player calms no giant, goes for no Legendary, buys no drink, puts no beast to bed
		-- and has nobody to help.
		expect(left).toEqual({
			giant = true,
			legendary = true,
			drink = true,
			help = true,
			nap = true,
		})
	end)
end)
