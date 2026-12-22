--!strict
-- Tests for the pace of the biomes and the carts: an active player buys Swamp between the first and
-- the second rebirth and Canyon between the third and the fourth, hunts in them and fills the cart
-- once it has one (decision D82, task R001-T107).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local OPTIONS: ProgressSim.Options = { seed = 1, plot = 4, seconds = 10000, trainPerTrip = 30 }
local SPRINT_4: ProgressSim.Options = {
	seed = 1,
	plot = 4,
	seconds = 30000,
	trainPerTrip = 30,
	world = ProgressSim.SPRINT_4,
}
-- The seconds of rebirths 1 to 6 in sprint 4, with seed 1 on plot 4 (docs/balance.md).
local SPRINT_4_REBIRTHS = { 918.3, 2399.9, 4377.0, 6663.8, 12335.7, 26411.0 }
-- The rebirth that gives the first cart.
local CART_REBIRTH = 2

-- Whether `at` is a moment after `from` and before `to`.
local function between(at: number?, from: number, to: number): boolean
	return at ~= nil and at > from and at < to
end

-- The most beasts delivered at one moment between `from` and `to`: those of one trip.
local function mostPerTrip(events: { ProgressSim.Event }, from: number, to: number): number
	local most, count, last = 0, 0, -1
	for _, event in events do
		if event.kind == "delivered" and event.at > from and event.at <= to then
			count = if event.at == last then count + 1 else 1
			last = event.at
			most = math.max(most, count)
		end
	end
	return most
end

describe("ProgressSim with biomes", function()
	it("buys Swamp after the first rebirth and before the second", function()
		local run = ProgressSim.run(OPTIONS)
		local times, at = ProgressSim.rebirthsAt(run.events), run.biomeAt.Swamp
		expect({ at = at, inTime = between(at, times[1], times[2]) }).toEqual({
			at = at,
			inTime = true,
		})
	end)

	if Biomes.Canyon then
		it("buys Canyon after the third rebirth and before the fourth", function()
			local run = ProgressSim.run(OPTIONS)
			local times, at = ProgressSim.rebirthsAt(run.events), run.biomeAt.Canyon
			expect({ at = at, inTime = between(at, times[3], times[4]) }).toEqual({
				at = at,
				inTime = true,
			})
		end)
	end

	it("delivers a Swamp beast after buying Swamp", function()
		local run = ProgressSim.run(OPTIONS)
		expect(run.firstHuntAt.Swamp).never.toBeNil()
		expect(run.firstHuntAt.Swamp).toBeGreaterThan(run.biomeAt.Swamp)
	end)
end)

describe("ProgressSim with carts", function()
	it("brings two beasts in one trip once the cart arrives", function()
		local events = ProgressSim.run(OPTIONS).events
		local times = ProgressSim.rebirthsAt(events)
		local cart = CartRules.cartFor(RebirthRules.cartsFor(CART_REBIRTH))
		assert(cart, "the second rebirth gives a cart")
		expect(mostPerTrip(events, 0, times[CART_REBIRTH])).toBe(1)
		expect(mostPerTrip(events, times[CART_REBIRTH], times[CART_REBIRTH + 1])).toBe(cart.Slots)
	end)

	it("gives the sprint 4 numbers without biomes or carts", function()
		local run = ProgressSim.run(SPRINT_4)
		local times = ProgressSim.rebirthsAt(run.events)
		for index, expected in SPRINT_4_REBIRTHS do
			expect(times[index]).toBeCloseTo(expected, 0)
		end
		expect(run.biomeAt).toEqual({})
	end)
end)
