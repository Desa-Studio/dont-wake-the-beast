--!strict
-- Tests for how much the Golden Hour gives (spec 012, AS): who plays all of it, always takes the best mutated beast in
-- sight and trains gets to their next rebirths a little earlier, and nobody has to be there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEEDS = 20
-- The most of what was left to a rebirth that the hour may take off, as a mean of all the games, and how many of them
-- may go over it: a new player gets to their first one some minutes sooner or later by the luck of one beast.
local MOST_SHARE, MOST_OVER = 0.1, 2
-- And how much at the very most.
local WORST_SHARE = 0.2
-- When it begins: with a new player, just before their first rebirth and between the next ones.
local STARTS: { number } = { 0, 900, 2400 }
local REBIRTHS = 3

local function rebirths(seed: number, hourAt: number, hour: boolean): { number }
	local world = table.clone(ProgressSim.FULL) :: any
	world.hourAt, world.hour, world.picks = hourAt, hour, true
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = seed % 8 + 1,
		seconds = 9000,
		trainPerTrip = 30,
		world = world :: SimState.World,
	}).events)
end

-- For each of the next rebirths, the share of what was left to it that the hour took off in each game.
local function gains(hourAt: number): { { number } }
	local found: { { number } } = {}
	for seed = 1, SEEDS do
		local without, with = rebirths(seed, hourAt, false), rebirths(seed, hourAt, true)
		local turn = 0
		for index, at in without do
			if at > hourAt and with[index] and turn < REBIRTHS then
				turn += 1
				found[turn] = found[turn] or {}
				table.insert(found[turn], (at - with[index]) / (at - hourAt))
			end
		end
	end
	return found
end

describe("ProgressSim with the Golden Hour", function()
	for _, hourAt in STARTS do
		it(`takes little off the way to a rebirth when it begins at {hourAt} s`, function()
			local found = gains(hourAt)
			expect(#found).toBe(REBIRTHS)
			local best = 0
			for turn, shares in found do
				local sum, over = 0, 0
				for _, share in shares do
					sum += share
					over += if share > MOST_SHARE then 1 else 0
					expect(share).toBeLessThan(WORST_SHARE)
				end
				local mean = sum / #shares
				best = math.max(best, mean)
				expect({ turn, mean, mean <= MOST_SHARE, over <= MOST_OVER }).toEqual({
					turn,
					mean,
					true,
					true,
				})
			end
			-- It is worth being there.
			expect(best).toBeGreaterThan(0.01)
		end)
	end
end)
