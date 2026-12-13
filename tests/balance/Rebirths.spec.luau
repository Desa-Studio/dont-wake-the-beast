--!strict
-- Tests for the pace of the rebirths: an active player who trains after every trip rebirths for the
-- first time around minute 15 and for the second around minute 40, and each rebirth takes longer
-- than the one before (decision D73, task R001-T056).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BalanceSim = require(ReplicatedStorage.Tests.balance.BalanceSim)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the plan (R001-T056): the first rebirth from minute 12 to 18, the second from 35
-- to 45; and the goal of the spec, the first upgrade within 3 minutes.
local FIRST_REBIRTH: { number } = { 720, 1080 }
local SECOND_REBIRTH: { number } = { 2100, 2700 }
local FIRST_UPGRADE_SECONDS = 180
-- The rebirths whose pace the plan sets: those of Config.Rebirth before R001-T051 adds 7 to 10.
local PACED_REBIRTHS = 6

local OPTIONS: ProgressSim.Options = { seed = 1, plot = 4, seconds = 40000, trainPerTrip = 30 }

local function within(value: number?, window: { number }): boolean
	return value ~= nil and value >= window[1] and value <= window[2]
end

describe("ProgressSim", function()
	it("rebirths for the first time between minute 12 and 18", function()
		local at = ProgressSim.rebirthsAt(ProgressSim.run(OPTIONS))[1]
		expect({ at = at, within = within(at, FIRST_REBIRTH) }).toEqual({ at = at, within = true })
	end)

	it("rebirths for the second time between minute 35 and 45", function()
		local at = ProgressSim.rebirthsAt(ProgressSim.run(OPTIONS))[2]
		expect({ at = at, within = within(at, SECOND_REBIRTH) }).toEqual({ at = at, within = true })
	end)

	it("takes longer for each rebirth than for the one before", function()
		local times = ProgressSim.rebirthsAt(ProgressSim.run(OPTIONS))
		expect(#times >= PACED_REBIRTHS).toBe(true)
		local last, lastLength = 0, 0
		for index = 1, PACED_REBIRTHS do
			local length = times[index] - last
			expect({ index, length, length > lastLength }).toEqual({ index, length, true })
			last, lastLength = times[index], length
		end
	end)

	it("still buys the first upgrade before 180 s while training", function()
		local at = BalanceSim.firstPurchaseAt(ProgressSim.run(OPTIONS))
		expect(at).never.toBeNil()
		expect(at :: number).toBeLessThan(FIRST_UPGRADE_SECONDS)
	end)

	it("never has a negative balance", function()
		local events = ProgressSim.run(OPTIONS)
		expect(#events).toBeGreaterThan(0)
		for _, event in events do
			expect({ event.at, event.coins >= 0 }).toEqual({ event.at, true })
		end
	end)

	it("gives the same events for the same seed", function()
		expect(ProgressSim.run(OPTIONS)).toEqual(ProgressSim.run(OPTIONS))
	end)
end)
