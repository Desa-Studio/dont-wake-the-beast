--!strict
-- Tests for the mark over the beasts with a cart (decision D124): whoever fills it with what the mark
-- calls easy gets home, with any cart, and still brings a load worth the trip. HaulSim plays the trips
-- to Canyon, Frost and Volcano with every hazard of the map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local HaulPick = require(ReplicatedStorage.Tests.balance.HaulPick)
local HaulSim = require(ReplicatedStorage.Tests.balance.HaulSim)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Levels = { [Economy.UpgradeName]: number }
-- A player at the gate of `biome`, Canyon by default: the slots of its cart and its Speed.
type Case = { read slots: number, read speed: number, read biome: string? }
-- The share of the trips that got home and of those that did with everything asleep, the beasts they set
-- out for home with, and how many coins per second they add to the pen for each minute of trip.
type Summary = {
	read arrived: number,
	read asleep: number,
	read beasts: number,
	read worth: number,
}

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
-- The slowest trip to each later biome with each cart that goes there, as Hauls.spec finds them.
local FAR_CASES: { Case } = {
	{ slots = 3, speed = 10800, biome = "Frost" },
	{ slots = 5, speed = 8100, biome = "Frost" },
	{ slots = 4, speed = 27000, biome = "Volcano" },
	{ slots = 6, speed = 54000, biome = "Volcano" },
}
local EASY: HaulPick.Marks = { reach = true }
local RISKY: HaulPick.Marks = { reach = true, tight = true }
-- The least share of the carts filled by the mark that get home, and the beasts they bring on average
-- with every upgrade: two is what the first cart holds.
local HOME_SHARE = 0.85
local WORTH_BEASTS = 2
-- What the marks promise, on average over the carts with every upgrade. By the easy ones: how often the
-- cart gets home, and with everything still asleep. By the risky ones too: how often everything is
-- asleep at most and the cart gets home at least, and how much less often each than by the easy ones
-- alone. On the voxel map the way home is shorter than on the first one, and the risky ones wake up less
-- often than they did there (decision D61 of spec 003).
local EASY_HOME = 0.95
local EASY_ASLEEP = 0.7
local RISKY_ASLEEP = 0.65
local RISKY_ASLEEP_GAP = 0.2
local RISKY_HOME = 0.5
local RISKY_GAP = 0.05
-- With four maps the luck of a few trips moved the shares by up to 0.15.
local MAPS = 30
local PLOTS: { number } = { 4, 8 }

local function average(run: (seed: number, plot: number) -> HaulSim.Result): Summary
	local trips, arrived, asleep = MAPS * #PLOTS, 0, 0
	local beasts, coins, seconds = 0, 0, 0
	for seed = 1, MAPS do
		for _, plot in PLOTS do
			local result = run(seed, plot)
			arrived += if result.arrived then 1 else 0
			asleep += if result.arrived and result.asleep == result.beasts then 1 else 0
			beasts += result.beasts
			coins += result.coinsPerSecond
			seconds += result.seconds
		end
	end
	return {
		arrived = arrived / trips,
		asleep = asleep / trips,
		beasts = beasts / trips,
		worth = coins * 60 / seconds,
	}
end

local function playerOf(case: Case, levels: Levels, plot: number): HaulPick.Player
	return { speed = case.speed, levels = levels, slots = case.slots, plot = plot, calms = true }
end

local function wishOf(case: Case): HaulPick.Wish
	return { biome = case.biome or "Canyon", count = case.slots, rarest = "Epic" }
end

-- What byMark worked out, for the tests that look at the same trips: they always end the same.
local played: { [string]: Summary } = {}

-- The trips of a player who fills the cart with what the marks of `marks` say.
local function byMark(case: Case, levels: Levels, marks: HaulPick.Marks): Summary
	local key = `{table.find(CASES, case)} {levels.CalmKit} {marks.tight}`
	local known = played[key]
	if known == nil then
		known = average(function(seed: number, plot: number): HaulSim.Result
			return HaulSim.fill(playerOf(case, levels, plot), seed, wishOf(case), marks)
		end)
		played[key] = known
	end
	return known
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

describe("A cart filled with what the mark calls easy past Canyon", function()
	it("gets home from Frost and Volcano too, and with more than one beast", function()
		for _, case in FAR_CASES do
			local trips = average(function(seed: number, plot: number): HaulSim.Result
				return HaulSim.fill(playerOf(case, ALL, plot), seed, wishOf(case), EASY)
			end)
			local isWorth = trips.arrived >= HOME_SHARE and trips.beasts > 1
			expect({ case.biome, case.slots, trips.arrived, trips.beasts, isWorth }).toEqual({
				case.biome,
				case.slots,
				trips.arrived,
				trips.beasts,
				true,
			} :: { any })
		end
	end)
end)

-- The trips to Canyon with every upgrade by the marks of `marks`, on average over the carts.
local function overall(marks: HaulPick.Marks): Summary
	local arrived, asleep, beasts, worth = 0, 0, 0, 0
	for _, case in CASES do
		local summary = byMark(case, ALL, marks)
		arrived += summary.arrived / #CASES
		asleep += summary.asleep / #CASES
		beasts += summary.beasts / #CASES
		worth += summary.worth / #CASES
	end
	return { arrived = arrived, asleep = asleep, beasts = beasts, worth = worth }
end

describe("What each mark promises", function()
	it("easy: the cart gets home, most times with everything asleep", function()
		local easy = overall(EASY)
		expect(easy.arrived).toBeGreaterThanOrEqual(EASY_HOME)
		expect(easy.asleep).toBeGreaterThan(EASY_ASLEEP)
	end)

	it("risky: something wakes up much more often, and the cart may break", function()
		local easy, risky = overall(EASY), overall(RISKY)
		expect(risky.asleep).toBeLessThan(RISKY_ASLEEP)
		expect(risky.asleep).toBeLessThan(easy.asleep - RISKY_ASLEEP_GAP)
		expect(risky.arrived).toBeGreaterThan(RISKY_HOME)
		expect(risky.arrived).toBeLessThan(easy.arrived - RISKY_GAP)
	end)
end)
