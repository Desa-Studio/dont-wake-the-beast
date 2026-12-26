--!strict
-- Tests for how much the Golden Moons give (spec 017, LU): who always takes the beast that gives the most of all in sight,
-- those that a moon turned too, is reborn when anybody else is, and still brings home few golden ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS, PLOTS = 5, { 1, 4 }
-- Long past the fourth rebirth: with many biomes open there are more golden ones to pick.
local SECONDS = 3 * 3600
-- The seconds of the first two rebirths, in every game.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
-- The share of the beasts brought home that is Golden, as a mean of all the games: with more, one is no news, and
-- with less, as many as the odds of their birth give, the moon turns none.
local LEAST_GOLDEN = 0.18
-- Up to the second rebirth, and from it on.
local MOST_FIRST, MOST_LATE = 0.27, 0.3

local world = table.clone(ProgressSim.FULL) :: any
world.picks = true

local games: { { ProgressSim.Event } } = {}
for seed = 1, SEEDS do
	for _, plot in PLOTS do
		local options = { seed = seed, plot = plot, seconds = SECONDS, trainPerTrip = 30 } :: any
		options.world = world :: SimState.World
		table.insert(games, ProgressSim.run(options).events)
	end
end

-- The share of what came home in each game from its second rebirth on, or until then, that is Golden.
local function goldenShare(isLate: boolean): number
	local golden, all = 0, 0
	for _, events in games do
		local second = ProgressSim.rebirthsAt(events)[2]
		for _, event in events do
			if event.kind == "delivered" and (event.at > second) == isLate then
				all += 1
				golden += if string.find(event.detail, "Golden") then 1 else 0
			end
		end
	end
	return golden / all
end

describe("Who always takes the best beast in sight", function()
	it("is reborn in time", function()
		for number, events in games do
			local rebirths = ProgressSim.rebirthsAt(events)
			for index, window in WINDOWS do
				local at = rebirths[index] or math.huge
				local isIn = at >= window[1] and at <= window[2]
				expect({ number, at, isIn }).toEqual({ number, at, true })
			end
		end
	end)

	for _, isLate in { false, true } do
		local name = if isLate then "from the second rebirth to three hours" else "until then"
		it(`brings home few golden ones {name}`, function()
			local share = goldenShare(isLate)
			local most = if isLate then MOST_LATE else MOST_FIRST
			local isFew = share >= LEAST_GOLDEN and share <= most
			expect({ share, isFew }).toEqual({ share, true })
		end)
	end
end)
