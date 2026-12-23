--!strict
-- Tests for the way home from Canyon with a full cart: hard, but worth it, and never a sure loss for
-- a player who has just paid for the biome (decision D117, task R001-T089). The players are the ones ProgressSim
-- finds at the gate, with the Speed and the upgrades they have then, and HaulSim plays their trips
-- with every hazard of the map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local HaulPick = require(ReplicatedStorage.Tests.balance.HaulPick)
local HaulSim = require(ReplicatedStorage.Tests.balance.HaulSim)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Levels = { [Economy.UpgradeName]: number }

-- What a set of trips came to: the share of them whose cart got home, the share of their beasts that
-- got there asleep, and the coins per second they brought for each minute they took.
type Summary = { read arrived: number, read asleep: number, read worth: number }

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
-- Every trip is played in the maps of these seeds, from the middle of the row and from one end.
local MAPS = 4
local PLOTS: { number } = { 4, 8 }
-- How many of the trips with each cart are tried: the slowest that find enough beasts within reach,
-- so the first ones after the rebirth.
local SLOWEST = 3
-- The highest Speed the first of them may have, by slots: a trip that does not find enough beasts is
-- skipped, and a balance that skipped them all up to a fast player would pass unseen.
local FIRST_SPEED: { [number]: number } = { [3] = 3600, [4] = 3600, [5] = 28350 }
table.freeze(FIRST_SPEED)

-- The trips to Canyon of a whole game, one for each cart, Speed and upgrades it went there with.
local function tripsToCanyon(): { ProgressSim.Outing }
	local run = ProgressSim.run({ seed = 2, plot = 4, seconds = 30000, trainPerTrip = 30 })
	local seen: { [string]: boolean }, trips = {}, {}
	for _, outing in run.outings do
		local levels = outing.levels
		local key = `{outing.slots} {outing.speed} {levels.Cage} {levels.Suspension}`
		if outing.biome == "Canyon" and not seen[key] then
			seen[key] = true
			table.insert(trips, outing)
		end
	end
	return trips
end

local TRIPS = tripsToCanyon()

-- Those with the cart of `slots` slots, from the slowest player to the fastest.
local function tripsWith(slots: number): { ProgressSim.Outing }
	local trips = {}
	for _, outing in TRIPS do
		if outing.slots == slots then
			table.insert(trips, outing)
		end
	end
	table.sort(trips, function(a: ProgressSim.Outing, b: ProgressSim.Outing): boolean
		return a.speed < b.speed
	end)
	return trips
end

-- The trips of a player who has just bought Canyon.
local FIRST_TRIPS = tripsWith(Carts.Carts[1].Slots)

-- The player of `outing` as it sets out from `plot`, with `levels` or its own and, unless
-- `calms` is false, ready to use Calm.
local function playerOf(
	outing: ProgressSim.Outing,
	plot: number,
	levels: Levels?,
	calms: boolean?
): HaulPick.Player
	return {
		speed = outing.speed,
		levels = levels or outing.levels,
		slots = outing.slots,
		plot = plot,
		calms = calms ~= false,
	}
end

-- Plays the trip of `outing` for `wish`, with `levels` or its own, in every map, from every plot.
-- Every cart sets out for as many beasts as `wish` says: fewer would be an easier trip.
local function play(
	outing: ProgressSim.Outing,
	wish: HaulPick.Wish,
	levels: Levels?,
	calms: boolean?
): Summary
	local trips, arrived, beasts, asleep, coins, seconds = 0, 0, 0, 0, 0, 0
	for seed = 1, MAPS do
		for _, plot in PLOTS do
			local player = playerOf(outing, plot, levels, calms)
			local spawns = HaulPick.pick(player, seed, wish)
			assert(#spawns == wish.count, `only {#spawns} are reach at {outing.speed} of Speed`)
			local result = HaulSim.run(player, seed, spawns)
			trips += 1
			arrived += if result.arrived then 1 else 0
			beasts += result.beasts
			asleep += result.asleep
			coins += result.coinsPerSecond
			seconds += result.seconds
		end
	end
	return { arrived = arrived / trips, asleep = asleep / beasts, worth = coins * 60 / seconds }
end

-- Whether every map has, from every plot, as many beasts within reach as `wish` says.
local function canFill(outing: ProgressSim.Outing, wish: HaulPick.Wish): boolean
	for seed = 1, MAPS do
		for _, plot in PLOTS do
			if #HaulPick.pick(playerOf(outing, plot), seed, wish) < wish.count then
				return false
			end
		end
	end
	return true
end

-- A full cart of `outing` with the best of `biome`.
local function full(outing: ProgressSim.Outing, biome: string): HaulPick.Wish
	return { biome = biome, count = outing.slots, rarest = "Epic" }
end

-- What each of FIRST_TRIPS comes to with a full cart from Canyon and the upgrades of its player:
-- worked out once, as two tests read it.
local firstFull: { [ProgressSim.Outing]: Summary } = {}

local function fullFirst(outing: ProgressSim.Outing): Summary
	firstFull[outing] = firstFull[outing] or play(outing, full(outing, "Canyon"))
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
			local arrived = play(outing, full(outing, "Canyon"), FEW_UPGRADES).arrived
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
			bare += play(outing, full(outing, "Canyon"), NO_UPGRADES).arrived / #FIRST_TRIPS
			careless += play(outing, full(outing, "Canyon"), nil, false).asleep / #FIRST_TRIPS
		end
		expect(bare).toBeLessThan(RISKY_SHARE)
		expect(careless).toBeLessThan(CARELESS_SHARE)
	end)

	it("pay more for their time than a full cart of Swamp or a single beast", function()
		for _, outing in FIRST_TRIPS do
			local canyon = fullFirst(outing).worth
			local swamp = play(outing, full(outing, "Swamp")).worth
			local one = play(outing, { biome = "Canyon", count = 1, rarest = "Epic" }).worth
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
	-- lighter load that is not. The marks find it by themselves: see Marks.spec. The fifth
	-- cart comes with the last rebirth, when the pen of the simulated player has nothing to gain.
	it("brings home, as soon as it can, the common beasts of all its slots but one", function()
		for index = 2, #Carts.Carts - 1 do
			local slots, tried = Carts.Carts[index].Slots, 0
			local wish: HaulPick.Wish = { biome = "Canyon", count = slots - 1, rarest = "Common" }
			for _, outing in tripsWith(slots) do
				if tried == SLOWEST or not canFill(outing, wish) then
					continue
				end
				if tried == 0 then
					expect(outing.speed).toBeLessThanOrEqual(FIRST_SPEED[slots])
				end
				tried += 1
				local arrived = play(outing, wish).arrived
				expect({ slots, outing.speed, arrived, arrived >= SAFE_SHARE }).toEqual({
					slots,
					outing.speed,
					arrived,
					true,
				})
			end
			expect({ slots, tried }).toEqual({ slots, SLOWEST })
		end
	end)
end)
