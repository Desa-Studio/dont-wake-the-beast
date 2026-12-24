--!strict
-- Tests for the pace of the biomes and the carts: an active player buys Swamp between the first and
-- the second rebirth and Canyon between the third and the fourth, hunts in them and fills the cart
-- once it has one, with no more beasts than the map holds (decision D82, task R001-T107); and for
-- the sizes of what it brings (decision D96, task R001-T089).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local OPTIONS: ProgressSim.Options = { seed = 1, plot = 4, seconds = 10000, trainPerTrip = 30 }
-- The same without the nights: a Golden Moon brings more mutations, which has nothing to do with the sizes.
local NO_NIGHTS: SimState.World = table.clone(ProgressSim.FULL) :: any
(NO_NIGHTS :: any).nights = false
local SIZES: ProgressSim.Options = {
	seed = 1,
	plot = 4,
	seconds = 10000,
	trainPerTrip = 30,
	world = NO_NIGHTS,
}
-- Up to where the player goes for the Epic of Canyon, one of a kind, with a cart of five slots.
local LATE: ProgressSim.Options = { seed = 1, plot = 4, seconds = 30000, trainPerTrip = 30 }
local SPRINT_4: ProgressSim.Options = {
	seed = 1,
	plot = 4,
	seconds = 30000,
	trainPerTrip = 30,
	world = ProgressSim.SPRINT_4,
}
-- The seconds of rebirths 1 to 6 in sprint 4, with seed 1 on plot 4 (docs/balance.md).
local SPRINT_4_REBIRTHS = { 918.3, 2399.9, 4377.0, 6663.8, 12335.7, 26411.0 }
-- The game of sprint 5, and the seconds of its rebirths 1 to 6 with seed 1 on plot 4
-- (docs/balance.md).
local SPRINT_5: ProgressSim.Options = {
	seed = 1,
	plot = 4,
	seconds = 16000,
	trainPerTrip = 30,
	world = ProgressSim.SPRINT_5,
}
local SPRINT_5_REBIRTHS = { 918.3, 2503.4, 4786.8, 7689.9, 11025.3, 14912.1 }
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

-- The species, the mutation and the size of each delivery of `events`, in order.
local function deliveriesOf(events: { ProgressSim.Event }): { { string } }
	local deliveries = {}
	for _, event in events do
		if event.kind == "delivered" then
			table.insert(deliveries, string.split(event.detail, " "))
		end
	end
	return deliveries
end

-- The deliveries that say `word`, a mutation or a size, among the first `count`: 1 for each one that
-- does and 0 for each one that does not.
local function marks(deliveries: { { string } }, word: string, count: number): { number }
	local found = {}
	for index = 1, count do
		found[index] = if table.find(deliveries[index], word) then 1 else 0
	end
	return found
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

	it("gives the sprint 5 numbers without sizes or rewards", function()
		local times = ProgressSim.rebirthsAt(ProgressSim.run(SPRINT_5).events)
		for index, expected in SPRINT_5_REBIRTHS do
			expect(times[index]).toBeCloseTo(expected, 0)
		end
	end)

	it("brings no more of a species in one trip than the map holds", function()
		local held: { [string]: number } = {}
		for _, biome in Biomes do
			for _, band in biome.Species do
				held[band.species] = band.count
			end
		end
		local trips: { [string]: number } = {}
		for _, event in ProgressSim.run(LATE).events do
			if event.kind == "delivered" then
				local species = string.split(event.detail, " ")[1]
				local key = `{species} at {event.at}`
				trips[key] = (trips[key] or 0) + 1
				expect({ key, trips[key] <= held[species] }).toEqual({ key, true })
			end
		end
	end)
end)

describe("ProgressSim with sizes", function()
	it("brings large and small beasts home", function()
		local deliveries = deliveriesOf(ProgressSim.run(OPTIONS).events)
		local all = #deliveries
		expect(table.find(marks(deliveries, "Large", all), 1)).never.toBeNil()
		expect(table.find(marks(deliveries, "Small", all), 1)).never.toBeNil()
	end)

	it("rolls the same mutations with sizes and without them (D96)", function()
		local with = deliveriesOf(ProgressSim.run(SIZES).events)
		local without = deliveriesOf(ProgressSim.run(SPRINT_5).events)
		local count = math.min(#with, #without)
		expect(count).toBeGreaterThan(50)
		expect(marks(with, "Golden", count)).toEqual(marks(without, "Golden", count))
	end)
end)
