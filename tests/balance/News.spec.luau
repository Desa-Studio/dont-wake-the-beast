--!strict
-- Tests for how long an active player goes without anything new (spec 011, AE): after the first two hours the
-- species of Frost and Volcano come one by one, halfway through each rebirth, and never all at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local NewsSim = require(ReplicatedStorage.Tests.balance.NewsSim)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 5
local WHOLE_GAME_SECONDS = 45000
local HOUR = 3600
-- The longest stretch with nothing new, on average over the games: from the third hour to the sixth and past it.
local MIDDLE = { from = 2 * HOUR, to = 6 * HOUR, most = 42 * 60 }
local END = { from = 6 * HOUR, to = math.huge, most = 80 * 60 }
-- A game with more trips than others may go a little past it.
local UNLUCKY_SHARE = 1.25

-- Who goes for what is new and uses what the game has, but does nothing over and over for a bit more.
local ACTIVE: SimState.World = table.clone(ProgressSim.FULL) :: any
(ACTIVE :: any).seeks = true
(ACTIVE :: any).peddler = true
(ACTIVE :: any).dreams = true
(ACTIVE :: any).mothers = true

local runs: { ProgressSim.Run } = {}
for seed = 1, SEEDS do
	runs[seed] = ProgressSim.run({
		seed = seed,
		plot = 4,
		seconds = WHOLE_GAME_SECONDS,
		trainPerTrip = 30,
		world = ACTIVE,
	})
end

local SPANS: { [string]: { read from: number, read to: number, read most: number } } = {
	["from the third hour to the sixth"] = MIDDLE,
	["after the sixth"] = END,
}

describe("What is new for an active player", function()
	for name, span in SPANS do
		it(`never takes long to come {name}`, function()
			local mean = 0
			for seed, run in runs do
				local gap = NewsSim.longest(NewsSim.gaps(run.events), span.from, span.to)
				assert(gap, "a stretch with nothing new")
				local seconds = gap.to - gap.from
				mean += seconds / SEEDS
				local label = `seed {seed}: {gap.after} > {gap.before}, {seconds} s`
				local isShort = seconds <= span.most * UNLUCKY_SHARE
				expect(`{label}: {isShort}`).toBe(`{label}: true`)
			end
			expect({ mean, mean <= span.most }).toEqual({ mean, true })
		end)
	end

	it(
		"comes one by one: no two species of Frost or of Volcano within a rebirth, but the first",
		function()
			local rarer: { string } = {
				"frost_uncommon",
				"frost_rare",
				"frost_epic",
				"volcano_uncommon",
				"volcano_rare",
				"volcano_epic",
			}
			for seed, run in runs do
				expect(#ProgressSim.rebirthsAt(run.events)).toBe(#Rebirth.Steps)
				local rebirths, found = 0, {} :: { [string]: number }
				for _, event in run.events do
					local species = string.split(event.detail, " ")[1]
					if event.kind == "rebirth" then
						rebirths += 1
					elseif event.kind == "delivered" and found[species] == nil then
						found[species] = rebirths
					end
				end
				for index, species in rarer do
					expect({ seed, species, found[species] }).toEqual({ seed, species, index + 3 })
				end
			end
		end
	)
end)
