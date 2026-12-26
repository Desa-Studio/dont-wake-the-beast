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

local SEEDS, PLOTS = 10, { 1, 4 }
-- The seconds of the first two rebirths, in every game.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
-- The share of the beasts brought home by then that is Golden, as a mean of all the games: with more, one is no news, and
-- with less, as many as the odds of their birth give, the moon turns none.
local LEAST_GOLDEN, MOST_GOLDEN = 0.18, 0.25

local world = table.clone(ProgressSim.FULL) :: any
world.picks = true

describe("Who always takes the best beast in sight", function()
	it("is reborn in time, with few golden beasts", function()
		local golden, all = 0, 0
		for seed = 1, SEEDS do
			for _, plot in PLOTS do
				local events = ProgressSim.run({
					seed = seed,
					plot = plot,
					seconds = WINDOWS[2][2],
					trainPerTrip = 30,
					world = world :: SimState.World,
				}).events
				local rebirths = ProgressSim.rebirthsAt(events)
				for index, window in WINDOWS do
					local at = rebirths[index] or math.huge
					local isIn = at >= window[1] and at <= window[2]
					expect({ seed, plot, at, isIn }).toEqual({ seed, plot, at, true })
				end
				for _, event in events do
					if event.kind == "delivered" and event.at <= rebirths[2] then
						all += 1
						golden += if string.find(event.detail, "Golden") then 1 else 0
					end
				end
			end
		end
		local share = golden / all
		expect({ share, share >= LEAST_GOLDEN and share <= MOST_GOLDEN }).toEqual({ share, true })
	end)
end)
