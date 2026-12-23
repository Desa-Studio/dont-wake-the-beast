--!strict
-- Tests for the mark over the beasts with a cart (decision D124): whoever fills it with what the mark
-- calls easy gets home, with any cart, and still brings a load worth the trip. HaulSim plays the trips
-- to Canyon with every hazard of the map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local HaulPick = require(ReplicatedStorage.Tests.balance.HaulPick)
local HaulSim = require(ReplicatedStorage.Tests.balance.HaulSim)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Levels = { [Economy.UpgradeName]: number }
-- A player at the gate of Canyon: the slots of its cart and its Speed.
type Case = { read slots: number, read speed: number }
type Summary = { read arrived: number, read beasts: number, read worth: number }

local ALL: Levels = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5 }
local FEW: Levels = { Pen = 4, Feeder = 0, CalmKit = 2, SoftGrip = 3, Cage = 2, Suspension = 2 }
local NONE: Levels = { Pen = 4, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
-- Each cart soon after the rebirth that gives it, and the two where a full cart of beasts that are easy
-- alone breaks nearly always (docs/balance.md).
local CASES: { Case } = {
	{ slots = 2, speed = 5400 },
	{ slots = 3, speed = 3600 },
	{ slots = 4, speed = 12600 },
	{ slots = 5, speed = 28350 },
	{ slots = 6, speed = 18000 },
}
local EASY: HaulPick.Marks = { reach = true }
local RISKY: HaulPick.Marks = { reach = true, tight = true }
-- The least share of the carts filled by the mark that get home, and the beasts they bring on average
-- with every upgrade: two is what the first cart holds.
local HOME_SHARE = 0.85
local WORTH_BEASTS = 2
local MAPS = 4
local PLOTS: { number } = { 4, 8 }

local function average(run: (seed: number, plot: number) -> HaulSim.Result): Summary
	local trips, arrived, beasts, coins, seconds = MAPS * #PLOTS, 0, 0, 0, 0
	for seed = 1, MAPS do
		for _, plot in PLOTS do
			local result = run(seed, plot)
			arrived += if result.arrived then 1 else 0
			beasts += result.beasts
			coins += result.coinsPerSecond
			seconds += result.seconds
		end
	end
	return { arrived = arrived / trips, beasts = beasts / trips, worth = coins * 60 / seconds }
end

local function playerOf(case: Case, levels: Levels, plot: number): HaulPick.Player
	return { speed = case.speed, levels = levels, slots = case.slots, plot = plot, calms = true }
end

local function wishOf(case: Case): HaulPick.Wish
	return { biome = "Canyon", count = case.slots, rarest = "Epic" }
end

-- The trips of a player who fills the cart with what the marks of `marks` say.
local function byMark(case: Case, levels: Levels, marks: HaulPick.Marks): Summary
	return average(function(seed: number, plot: number): HaulSim.Result
		return HaulSim.fill(playerOf(case, levels, plot), seed, wishOf(case), marks)
	end)
end

-- Those of one who fills it with beasts that are easy alone, as the mark said before.
local function oneByOne(case: Case, levels: Levels): Summary
	return average(function(seed: number, plot: number): HaulSim.Result
		local player = playerOf(case, levels, plot)
		return HaulSim.run(player, seed, HaulPick.pick(player, seed, wishOf(case)))
	end)
end

describe("A cart filled with what the mark calls easy", function()
	it("gets home with every cart, whatever the upgrades", function()
		for _, case in CASES do
			for index, levels in { ALL, FEW, NONE } do
				local arrived = byMark(case, levels, EASY).arrived
				expect({ case.slots, index, arrived, arrived >= HOME_SHARE }).toEqual({
					case.slots,
					index,
					arrived,
					true,
				})
			end
		end
	end)

	it("still brings a load worth the trip", function()
		for _, case in CASES do
			local beasts = byMark(case, ALL, EASY).beasts
			expect({ case.slots, beasts, beasts >= WORTH_BEASTS }).toEqual({
				case.slots,
				beasts,
				true,
			})
		end
	end)

	it(
		"pays much more than one full of beasts that are easy alone, where that one breaks",
		function()
			for _, case in { CASES[3], CASES[5] } do
				local before, now = oneByOne(case, ALL), byMark(case, ALL, EASY)
				expect(before.arrived).toBeLessThan(0.5)
				expect(now.worth).toBeGreaterThan(2 * before.worth)
			end
		end
	)
end)

describe("A cart filled with what the mark calls risky too", function()
	it("gets home less often: risky means something", function()
		local easy, risky = 0, 0
		for _, case in CASES do
			easy += byMark(case, ALL, EASY).arrived / #CASES
			risky += byMark(case, ALL, RISKY).arrived / #CASES
		end
		expect(risky).toBeLessThan(easy)
		expect(risky).toBeGreaterThan(0.25)
	end)
end)
