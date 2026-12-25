--!strict
-- Tests for HaulRules: the mark over one more beast counts what is already on board, with the rules of
-- the trip (decision D124).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local HOME = WorldLayout.plot(4).delivery.center
-- Where the common beasts of Canyon sleep, and where the Rare ones of Meadow do.
local CANYON = table.freeze({ x = 0, z = -980 })
local MEADOW = table.freeze({ x = 0, z = -340 })
local COMMON: HaulRules.Find = table.freeze({ species = "canyon_common", at = CANYON })

-- The third cart, with every upgrade, for a player with 12,600 of Speed.
local THIRD: HaulRules.Haul = table.freeze({
	home = HOME,
	speed = 12600,
	inCart = true,
	riders = {},
	calms = 5,
	cage = 325,
	softGrip = 0.25,
	suspension = 0.5,
})

-- THIRD with the fields of `changes` instead of its own.
local function haul(changes: { [string]: any }): HaulRules.Haul
	-- Reason: a copy with some fields changed is built loosely.
	local copy: any = table.clone(THIRD)
	for name, value in changes do
		copy[name] = value
	end
	return copy
end

-- `count` beasts of `species` and `size` on board, each with its bar at `sleep`.
local function riders(count: number, species: string, sleep: number, size: Beast.Size?)
	local list: { HaulRules.Rider } = {}
	for index = 1, count do
		list[index] = { species = species, size = size, sleep = sleep }
	end
	return list
end

describe("HaulRules.mark with nothing on board", function()
	it("says of a normal beast what MovementRules does", function()
		local rare = BeastRegistry.get("meadow_rare")
		local distance = math.sqrt((MEADOW.x - HOME.x) ^ 2 + (MEADOW.z - HOME.z) ^ 2)
		for _, speed in { 0, 150, 3000 } do
			local empty = haul({ speed = speed, inCart = false })
			local mark = HaulRules.mark(empty, { species = "meadow_rare", at = MEADOW })
			expect(mark).toBe(
				MovementRules.indicator(speed, rare.weight, rare.sleepDrain, distance)
			)
		end
	end)

	it("counts the size: what is easy when normal is risky when large", function()
		local player = haul({ speed = 150, inCart = false })

		expect(HaulRules.mark(player, { species = "meadow_rare", at = MEADOW })).toBe("reach")
		expect(HaulRules.mark(player, { species = "meadow_rare", size = "Large", at = MEADOW })).toBe(
			"tight"
		)
	end)
end)

describe("HaulRules.mark of one that needs the Calms", function()
	-- The player of the second day (spec 012, AN), who brought it home with five Calms and half its bar.
	local STAG: HaulRules.Find =
		table.freeze({ species = "meadow_legendary", at = { x = 0, z = -470 } })

	local function alone(changes: { [string]: any }): MovementRules.Indicator
		local player =
			haul({ speed = 2227, inCart = false, cage = 0, softGrip = 0.05, suspension = 0 })
		for name, value in changes do
			(player :: any)[name] = value
		end
		return HaulRules.mark(player, STAG)
	end

	it("is risky when they are enough and too heavy when they are not", function()
		expect(alone({ calms = 5 })).toBe("tight")
		expect(alone({ calms = 0 })).toBe("heavy")
		expect(alone({ speed = 0, calms = 1 })).toBe("heavy")
	end)

	it("is never easy because of them", function()
		expect(alone({ calms = 50 })).toBe("tight")
	end)

	it("is risky when it wakes up in a cart whose cage holds", function()
		expect(alone({ speed = 700, inCart = true, calms = 0, cage = 5 })).toBe("heavy")
		expect(alone({ speed = 700, inCart = true, calms = 0, cage = 5000 })).toBe("tight")
	end)
end)

describe("HaulRules.isWorthSending", function()
	-- From the plot of the middle, without a cart nor an upgrade but the Calm Kit.
	local function sends(species: string, z: number, speed: number, calms: number): boolean
		local bare =
			{ speed = speed, calms = calms, inCart = false, cage = 0, softGrip = 0, suspension = 0 }
		return HaulRules.isWorthSending(haul(bare), { species = species, at = { x = 0, z = z } })
	end

	it("keeps back a Legendary that wakes up on whoever only does what the screen says", function()
		-- Played on a phone from there: at 110 it woke up 3 seconds from home; from 300 on it got there.
		local sent: { [number]: boolean } = {}
		for _, speed in { 110, 300, 500, 999 } do
			sent[speed] = sends("meadow_legendary", -406, speed, 5)
		end
		expect(sent).toEqual({ [110] = false, [300] = true, [500] = true, [999] = true })
		expect(sends("meadow_legendary", -406, 999, 0)).toBe(false)
	end)

	it("sends a new player for a common one, also without a Calm", function()
		expect(sends("meadow_common", -140, 0, 2)).toBe(true)
		expect(sends("meadow_common", -140, 0, 0)).toBe(true)
	end)

	it("never sends for what is too heavy, nor with more Calms for less", function()
		for _, find in { COMMON, { species = "canyon_epic", at = CANYON } } :: { HaulRules.Find } do
			for _, speed in { 0, 900, 4000, 20000 } do
				local could = false
				for calms = 0, 5 do
					local player = haul({ speed = speed, inCart = false, cage = 0, calms = calms })
					local can = HaulRules.isWorthSending(player, find)
					expect(can and HaulRules.mark(player, find) == "heavy").toBe(false)
					expect(could and not can).toBe(false)
					could = can
				end
			end
		end
	end)

	it("counts what is on board", function()
		local tired =
			haul({ inCart = false, cage = 0, riders = riders(1, "canyon_common", 5), calms = 0 })
		expect(HaulRules.isWorthSending(haul({ calms = 5 }), COMMON)).toBe(true)
		expect(HaulRules.isWorthSending(tired, COMMON)).toBe(false)
	end)
end)

describe("HaulRules.isWorthSending for what is Easy", function()
	it("says yes in every biome, also without a Calm nor an upgrade", function()
		local bare =
			{ calms = 0, inCart = false, cage = 0, softGrip = 0, suspension = 0, speed = 150000 }
		for _, biome in WorldLayout.biomes() do
			local strip, band = WorldLayout.biome(biome), Biomes[biome].Species[1]
			local z = -(strip.start + (band.from + band.to) / 2 * strip.length)
			local player, find = haul(bare), { species = band.species, at = { x = 0, z = z } }
			local says =
				{ biome, HaulRules.mark(player, find), HaulRules.isWorthSending(player, find) }
			expect(says :: { any }).toEqual({ biome, "reach", true } :: { any })
		end
	end)
end)

describe("HaulRules.mark with beasts on board", function()
	it("is easy for the first ones, risky and then too heavy as the cart fills", function()
		local got: { MovementRules.Indicator } = {}
		for count = 0, 5 do
			local load = haul({ speed = 18000, riders = riders(count, "canyon_rare", 80) })
			got[count + 1] = HaulRules.mark(load, { species = "canyon_rare", at = CANYON })
		end

		local ranks: { [MovementRules.Indicator]: number } = { reach = 1, tight = 2, heavy = 3 }
		expect(got[1]).toBe("reach")
		expect(got[6]).toBe("heavy")
		for index = 2, #got do
			expect(ranks[got[index]] >= ranks[got[index - 1]]).toBe(true)
		end
	end)

	it("counts the size of those on board", function()
		-- Faster than THIRD: the potholes of Canyon are on every way home (decision D50 of spec 003).
		local small = haul({ speed = 14400, riders = riders(3, "canyon_rare", 90, "Small") })
		local large = haul({ speed = 14400, riders = riders(3, "canyon_rare", 90, "Large") })

		expect(HaulRules.mark(small, COMMON)).toBe("reach")
		expect(HaulRules.mark(large, COMMON)).never.toBe("reach")
	end)

	it("counts the bars as they are, the Calms that are left and the cage", function()
		local fresh, tired = riders(3, "canyon_common", 100), riders(3, "canyon_common", 25)

		expect(HaulRules.mark(haul({ riders = fresh }), COMMON)).toBe("reach")
		expect(HaulRules.mark(haul({ riders = tired }), COMMON)).toBe("tight")
		expect(HaulRules.mark(haul({ riders = tired, calms = 9 }), COMMON)).toBe("reach")
		expect(HaulRules.mark(haul({ riders = tired, calms = 0, cage = 20 }), COMMON)).toBe("heavy")
	end)
end)

describe("HaulRules.mark on the way home", function()
	it("counts that the others wake up sooner once one is awake", function()
		-- At their own pace the others would sleep long enough for a cage this big to hold.
		local load = riders(2, "canyon_common", 95)
		table.insert(load, { species = "canyon_common", sleep = 0 })

		expect(HaulRules.mark(haul({ riders = load, calms = 0, cage = 525 }), COMMON)).toBe("heavy")
	end)

	it("counts that one that gets restless on the way slows down the rest of it", function()
		-- At the pace they set out with, nobody would wake up.
		local load = haul({ riders = riders(2, "canyon_common", 75), calms = 0 })

		expect(HaulRules.mark(load, COMMON)).toBe("tight")
	end)

	it("gives an answer from anywhere", function()
		-- 1 stud apart: rounding once left a way that never ended.
		local load = riders(1, "canyon_common", 80)
		for z = -1260, -300 do
			local find: HaulRules.Find = { species = "canyon_common", at = { x = 0, z = z } }
			expect(HaulRules.mark(haul({ riders = load }), find)).toBe("reach")
		end
	end)
end)

describe("HaulRules.mark while the player captures", function()
	local DAMAGE = BeastRegistry.get("canyon_common").cageDamage
	-- One step from home: what the cage loses, it loses while the player holds Capture.
	local AT_HOME: HaulRules.Find =
		table.freeze({ species = "canyon_common", at = { x = HOME.x, z = HOME.z - 1 } })

	-- The mark with one beast awake on board, `other` besides, and a cage that holds that one for `seconds`.
	local function markFor(seconds: number, other: HaulRules.Rider?): MovementRules.Indicator
		local load = riders(1, "canyon_common", 0)
		if other then
			table.insert(load, other)
		end
		local cage = DAMAGE * seconds
		return HaulRules.mark(
			haul({ riders = load, calms = 0, cage = cage, softGrip = 0 }),
			AT_HOME
		)
	end

	it("counts what one that is awake takes from the cage meanwhile", function()
		expect(markFor(Trip.CaptureHoldSeconds)).toBe("heavy")
		expect(markFor(Trip.CaptureHoldSeconds + 0.5)).toBe("tight")
	end)

	it("counts that the others drain faster meanwhile, and wake up", function()
		-- Asleep for the whole hold at its own pace, but not at that of a cart with one awake.
		local drain = BeastRegistry.get("canyon_common").sleepDrain
		local other = { species = "canyon_common", sleep = drain * (Trip.CaptureHoldSeconds + 0.2) }

		expect(markFor(Trip.CaptureHoldSeconds + 0.3, other)).toBe("heavy")
		expect(markFor(Trip.CaptureHoldSeconds + 1, other)).toBe("tight")
	end)
end)

describe("HaulRules.mark at its limits", function()
	local EPIC: HaulRules.Find = table.freeze({ species = "canyon_epic", at = CANYON })

	it("never says better of a beast than it would of it alone", function()
		local tame = riders(1, "meadow_common", 100)
		local none = { speed = 900, calms = 0, cage = 1 }

		expect(HaulRules.mark(haul(none), EPIC)).toBe("heavy")
		expect(HaulRules.mark(haul({ speed = 900, calms = 50 }), EPIC)).toBe("tight")
		expect(HaulRules.mark(haul({ speed = 900, calms = 50, riders = tame }), EPIC)).toBe("tight")
	end)

	it("has nothing to hold one that wakes up without a cart", function()
		local tired = riders(1, "canyon_common", 5)
		local arms = haul({ inCart = false, riders = tired, calms = 0 })

		expect(HaulRules.mark(arms, COMMON)).toBe("heavy")
	end)
end)

describe("HaulRules.potholesFrom", function()
	it("counts only those on the way home: more of them the deeper it is", function()
		expect(HaulRules.potholesFrom(0)).toBe(0)
		-- The 8 rows of Meadow, with 10 studs of hole in every 16.
		expect(HaulRules.potholesFrom(-300)).toBe(5)
		expect(HaulRules.potholesFrom(-1260)).toBe(10)
	end)
end)
