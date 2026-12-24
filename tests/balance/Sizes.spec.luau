--!strict
-- Tests for the sizes of the beasts in the simulators (decision D96, task R001-T089): a Large one
-- weighs and pays more for the player of HuntSim and for that of HaulSim, as it does in the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Sizes = require(ReplicatedStorage.Shared.Config.Sizes)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local HaulMap = require(ReplicatedStorage.Tests.balance.HaulMap)
local HaulPick = require(ReplicatedStorage.Tests.balance.HaulPick)
local HaulSim = require(ReplicatedStorage.Tests.balance.HaulSim)
local HuntSim = require(ReplicatedStorage.Tests.balance.HuntSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A game with nothing but the first biome: no carts and no sizes but those the test gives.
local PLAIN: SimState.World = {
	biomes = { "Meadow" },
	carts = false,
	swaps = false,
	sizes = false,
	collects = false,
	rewards = false,
	finds = false,
	goals = false,
	nights = false,
}
-- The player of HaulSim: one who has just bought Canyon, with every upgrade.
local HAULER: HaulPick.Player = {
	speed = 4860,
	levels = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5 },
	slots = 2,
	plot = 4,
	calms = true,
}
-- The maps whose beasts are counted, and how far their share of a size may be from its chance.
local MAPS = 40
local MARGIN = 0.03

-- How long the first trip of a new player takes when its beast has `size`.
local function huntSeconds(size: Beast.Size?): number
	local state = SimState.new({ seed = 1, plot = 4, seconds = 900 }, PLAIN)
	local trip = HuntSim.nextTrip(state)
	assert(trip, "a new player has a trip to make")
	expect(HuntSim.hunt(state, {
		target = trip.target,
		count = 1,
		sizes = if size then { [1] = size } else {},
	})).toBe(true)
	return state.now
end

-- The trip of HAULER for the first beast it would pick in Canyon, as if it had `size`.
local function haul(size: Beast.Size?): HaulSim.Result
	local picked = HaulPick.pick(HAULER, 1, { biome = "Canyon", count = 1, rarest = "Common" })[1]
	return HaulSim.run(
		HAULER,
		1,
		{ { species = picked.species, point = picked.point, size = size } }
	)
end

describe("The sizes in the simulators", function()
	it("slow a hunt with a Large beast and speed up one with a Small beast", function()
		expect(huntSeconds("Large")).toBeGreaterThan(huntSeconds())
		expect(huntSeconds("Small")).toBeLessThan(huntSeconds())
	end)

	it("slow the way home from Canyon with a Large beast and make it pay more", function()
		local normal, large = haul(), haul("Large")
		expect(large.arrived).toBe(true)
		expect(large.seconds).toBeGreaterThan(normal.seconds)
		expect(large.coinsPerSecond).toBeCloseTo(normal.coinsPerSecond * Sizes.Large.Coins)
	end)

	it("come out in the maps as often as their chances say", function()
		local count = 0
		local bySize: { [Beast.Size]: number } = { Small = 0, Large = 0 }
		for seed = 1, MAPS do
			for _, beast in HaulMap.beasts(seed, "Canyon") do
				count += 1
				if beast.size then
					bySize[beast.size] += 1
				end
			end
		end
		for size, seen in bySize do
			expect(math.abs(seen / count - Sizes[size].Chance)).toBeLessThan(MARGIN)
		end
	end)
end)
