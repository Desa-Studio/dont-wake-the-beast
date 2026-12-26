--!strict
-- Tests for how much the Golden Hour gives (spec 012, AS): who plays all of it alone, with the beasts that turn as it
-- begins, always takes the one that gives the most of all in sight and trains gets to their next rebirths a little earlier, and nobody has to be there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 20
-- The most of what was left to a rebirth that the hour may take off, as a mean of all the games, and in the luckiest
-- one: a player gets to it some minutes sooner or later by the luck of one beast.
local MOST_SHARE, WORST_SHARE = 0.1, 0.2
-- When it begins: with a new player, just before their first rebirth and between the next ones.
local STARTS: { number } = { 0, 900, 2400 }
local REBIRTHS = 3
-- Of one that was nearer than this as it began, a share says nothing: it may come so many seconds sooner.
local LEAST_LEFT, MOST_SECONDS = 300, 30

local function rebirths(seed: number, hourAt: number, hour: boolean): { number }
	local world = table.clone(ProgressSim.FULL) :: any
	world.hourAt, world.hour, world.picks = hourAt, hour, true
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = seed % 8 + 1,
		seconds = 12000,
		trainPerTrip = 30,
		world = world :: SimState.World,
	}).events)
end

-- For each of the next rebirths, the share of what was left to it that the hour took off in each game that was not
-- about to get to it; and the most seconds it took off one that was.
local function gains(hourAt: number): ({ { number } }, number)
	local found: { { number } }, most = {}, 0
	for seed = 1, SEEDS do
		local without, with = rebirths(seed, hourAt, false), rebirths(seed, hourAt, true)
		local turn = 0
		for index, at in without do
			local left = at - hourAt
			if left <= 0 or with[index] == nil or turn == REBIRTHS then
				continue
			end
			turn += 1
			found[turn] = found[turn] or {}
			if left >= LEAST_LEFT then
				table.insert(found[turn], (at - with[index]) / left)
			else
				most = math.max(most, at - with[index])
			end
		end
	end
	return found, most
end

describe("ProgressSim with the Golden Hour", function()
	for _, hourAt in STARTS do
		it(`takes little off the way to a rebirth when it begins at {hourAt} s`, function()
			local found, most = gains(hourAt)
			expect(most <= MOST_SECONDS).toBe(true)
			expect(#found).toBe(REBIRTHS)
			local best = 0
			for turn, shares in found do
				local sum = 0
				for _, share in shares do
					sum += share
					expect(share).toBeLessThan(WORST_SHARE)
				end
				local mean = sum / #shares
				best = math.max(best, mean)
				expect({ turn, mean, mean <= MOST_SHARE }).toEqual({ turn, mean, true })
			end
			-- It is worth being there.
			expect(best).toBeGreaterThan(0.01)
		end)
	end
end)
