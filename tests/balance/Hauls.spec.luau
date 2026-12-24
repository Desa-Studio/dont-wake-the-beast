--!strict
-- Tests for the way home from Canyon with a full cart: hard, but worth it, and never a sure loss for
-- a player who has just paid for the biome (decision D117, task R001-T089). The players are the ones ProgressSim
-- finds at the gate, with the Speed and the upgrades they have then, and HaulSim plays their trips
-- with every hazard of the map (HaulTrips). Stages.spec asks the same of Frost and Volcano.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local HaulMap = require(ReplicatedStorage.Tests.balance.HaulMap)
local HaulPick = require(ReplicatedStorage.Tests.balance.HaulPick)
local HaulSim = require(ReplicatedStorage.Tests.balance.HaulSim)
local HaulTrips = require(ReplicatedStorage.Tests.balance.HaulTrips)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Levels = HaulTrips.Levels
type Summary = HaulTrips.Summary

-- The least share of full carts that gets home, and the most that does without a single upgrade.
local SAFE_SHARE = 0.75
local RISKY_SHARE = 0.25
-- Of the beasts of a player with every upgrade who never uses Calm, fewer than half get home asleep.
local CARELESS_SHARE = 0.5
-- The upgrades of a player who spent on them this share of the price of Canyon, at most.
local FEW_UPGRADES: Levels =
	{ Pen = 4, Feeder = 0, CalmKit = 2, SoftGrip = 3, Cage = 2, Suspension = 2 }
local FEW_UPGRADES_SHARE = 0.03
local NO_UPGRADES: Levels =
	{ Pen = 4, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
-- The maps of a share that the luck of a few of them would move: the trips without upgrades or Calm get
-- home by a second or two (decision D50 of spec 003).
local MANY_MAPS = 32
-- How many of the trips with each cart are tried: the slowest that find enough beasts within reach,
-- so the first ones after the rebirth.
local SLOWEST = 3
-- The biomes that the player goes to with each later cart. With the fourth it no longer goes to Canyon,
-- and the fifth comes with the last rebirth, when the pen of the simulated player has little to gain.
-- `first` is the highest Speed the first of those trips may have: a trip that does not find enough beasts
-- is skipped, and a balance that skipped them all up to a fast player would pass unseen.
local LATER_CARTS: { { read cart: number, read biome: string, read first: number } } = {
	{ cart = 2, biome = "Canyon", first = 3600 },
	{ cart = 3, biome = "Canyon", first = 3600 },
	{ cart = 2, biome = "Frost", first = 10800 },
	{ cart = 3, biome = "Frost", first = 8100 },
	{ cart = 4, biome = "Frost", first = 8100 },
	{ cart = 3, biome = "Volcano", first = 27000 },
	{ cart = 4, biome = "Volcano", first = 28350 },
}

-- The trips of a player who has just bought Canyon.
local FIRST_TRIPS = HaulTrips.with(Carts.Carts[1].Slots, "Canyon")

-- What each of FIRST_TRIPS comes to with a full cart from Canyon and the upgrades of its player:
-- worked out once, as two tests read it.
local firstFull: { [HaulTrips.Outing]: Summary } = {}

local function fullFirst(outing: HaulTrips.Outing): Summary
	firstFull[outing] = firstFull[outing]
		or HaulTrips.play(outing, HaulTrips.full(outing, "Canyon"))
	return firstFull[outing]
end

-- The coins that `levels` cost, without those of Pen, which a rebirth keeps.
local function costOf(levels: Levels): number
	local coins = 0
	for name, level in levels do
		for below = 0, if name == "Pen" then -1 else level - 1 do
			coins += UpgradeRules.price(name, below) :: number
		end
	end
	return coins
end

describe("The first trips to Canyon", function()
	it("bring a full cart home", function()
		expect(#FIRST_TRIPS).toBeGreaterThan(0)
		for _, outing in FIRST_TRIPS do
			local arrived = fullFirst(outing).arrived
			expect({ outing.speed, arrived, arrived >= SAFE_SHARE }).toEqual({
				outing.speed,
				arrived,
				true,
			})
		end
	end)

	it("bring it home with a few cheap upgrades too", function()
		expect(costOf(FEW_UPGRADES)).toBeLessThan(BiomePrices.Canyon * FEW_UPGRADES_SHARE)
		for _, outing in FIRST_TRIPS do
			local arrived = HaulTrips.play(
				outing,
				HaulTrips.full(outing, "Canyon"),
				{ levels = FEW_UPGRADES }
			).arrived
			expect({ outing.speed, arrived, arrived >= SAFE_SHARE }).toEqual({
				outing.speed,
				arrived,
				true,
			})
		end
	end)

	it("are hard: they need the upgrades and Calm", function()
		local bare, careless = 0, 0
		for _, outing in FIRST_TRIPS do
			local wish = HaulTrips.full(outing, "Canyon")
			local without = HaulTrips.play(outing, wish, { levels = NO_UPGRADES, maps = MANY_MAPS })
			local still = HaulTrips.play(outing, wish, { careless = true, maps = MANY_MAPS })
			bare += without.arrived / #FIRST_TRIPS
			careless += still.asleep / #FIRST_TRIPS
		end
		expect(bare).toBeLessThan(RISKY_SHARE)
		expect(careless).toBeLessThan(CARELESS_SHARE)
	end)
end)

describe("The pay of the first trips to Canyon", function()
	it("is more for their time than a full cart of Swamp or a single beast", function()
		for _, outing in FIRST_TRIPS do
			local canyon = fullFirst(outing).worth
			local swamp = HaulTrips.play(outing, HaulTrips.full(outing, "Swamp")).worth
			local one =
				HaulTrips.play(outing, { biome = "Canyon", count = 1, rarest = "Epic" }).worth
			expect({ outing.speed, canyon, canyon > swamp, canyon > one }).toEqual({
				outing.speed,
				canyon,
				true,
				true,
			})
		end
	end)
end)

describe("Every later cart", function()
	-- A cart full of the rarest beasts can be too much for a while after a rebirth; there is always a
	-- lighter load that is not. The marks find it by themselves: see Marks.spec.
	it("brings home, as soon as it can, the common beasts of all its slots but one", function()
		for _, later in LATER_CARTS do
			local slots, biome, tried = Carts.Carts[later.cart].Slots, later.biome, 0
			local wish: HaulPick.Wish = { biome = biome, count = slots - 1, rarest = "Common" }
			for _, outing in HaulTrips.with(slots, biome) do
				if tried == SLOWEST or not HaulTrips.canFill(outing, wish) then
					continue
				end
				if tried == 0 then
					expect(outing.speed).toBeLessThanOrEqual(later.first)
				end
				tried += 1
				local arrived = HaulTrips.play(outing, wish).arrived
				expect({ biome, slots, outing.speed, arrived, arrived >= SAFE_SHARE }).toEqual({
					biome,
					slots,
					outing.speed,
					arrived,
					true,
				})
			end
			expect({ biome, slots, tried }).toEqual({ biome, slots, SLOWEST })
		end
	end)
end)

describe("The fifth cart in Volcano", function()
	-- The player who lost three trips of three with it (spec 007, J2): every upgrade, 54,000 of Speed.
	local ALL: Levels = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5 }
	local SPEED = 54000
	local PLOTS: { number } = { 1, 4, 8 }

	-- The share of the carts loaded with so many of each species that get home, in 20 maps.
	local function arrived(load: { [string]: number }): number
		local trips, home = 0, 0
		for seed = 1, 20 do
			local left, spawns = table.clone(load), {}
			local asleep = table.clone(HaulMap.beasts(seed, "Volcano"))
			table.sort(asleep, function(a: HaulMap.Sleeper, b: HaulMap.Sleeper): boolean
				return a.point.z < b.point.z
			end)
			for _, beast in asleep do
				if (left[beast.species] or 0) > 0 then
					left[beast.species] -= 1
					table.insert(spawns, beast)
				end
			end
			for _, plot in PLOTS do
				local player = { speed = SPEED, levels = ALL, slots = 6, plot = plot, calms = true }
				trips += 1
				home += if HaulSim.run(player, seed, spawns).arrived then 1 else 0
			end
		end
		return home / trips
	end

	it("loses the load the mark calls too heavy more often than not", function()
		local rares = arrived({ volcano_rare = 2, volcano_uncommon = 2, volcano_common = 2 })
		expect({ rares, rares < 0.5 }).toEqual({ rares, true })
	end)

	it("brings home a full one of common beasts", function()
		local commons = arrived({ volcano_uncommon = 1, volcano_common = 5 })
		expect({ commons, commons >= SAFE_SHARE }).toEqual({ commons, true })
	end)
end)
