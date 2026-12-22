--!strict
-- Tests for MovementRules: how Speed and weight become a walking speed, and the indicator that
-- tells a player whether a beast reaches home asleep.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beasts = require(ReplicatedStorage.Shared.Config.Beasts)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Digits a factor built from decimal shares has to match.
local DIGITS = 10
-- How far a bound built from decimal shares may be off.
local TOLERANCE = 1e-9
-- Values no Speed, weight, drain or distance may take.
local REFUSED = { -1, 0 / 0, math.huge, -math.huge }

local function pace(
	speed: number,
	weight: number,
	sprinting: boolean,
	restless: boolean
): MovementRules.Pace
	return { speed = speed, weight = weight, sprinting = sprinting, restless = restless }
end

-- Calls `call` with every refused value and expects each call to fail naming `name`.
local function expectRefused(name: string, call: (number) -> ())
	for _, value in REFUSED do
		expect(function()
			call(value)
		end).toThrow(`MovementRules: {name} `)
	end
end

describe("MovementRules.walkSpeed", function()
	it("walks at the base speed at Speed 0", function()
		expect(MovementRules.walkSpeed(0)).toBe(16)
	end)

	it("walks twice as fast at Speed 2000 and grows on the way", function()
		expect(MovementRules.walkSpeed(2000)).toBe(32)
		expect(MovementRules.walkSpeed(1000) < MovementRules.walkSpeed(2000)).toBe(true)
	end)

	it("never reaches three times the base speed", function()
		local fastest = MovementRules.walkSpeed(1e6)

		expect(fastest > 47.9).toBe(true)
		expect(fastest < 48).toBe(true)
	end)
end)

describe("MovementRules.loadFactor", function()
	it("slows a new player carrying a Common of Meadow by 10 % at most", function()
		local checked = 0
		for _, species in Beasts do
			if species.biome == "Meadow" and species.rarity == "Common" then
				checked += 1
				-- The share 1 - CommonMeadowMaxSlow is itself rounded, so the bound allows for it.
				local floor = 1 - Movement.CommonMeadowMaxSlow - TOLERANCE
				expect(MovementRules.loadFactor(0, species.weight)).toBeGreaterThanOrEqual(floor)
			end
		end
		expect(checked > 0).toBe(true)
	end)

	it("never slows below 35 %", function()
		expect(MovementRules.loadFactor(0, 1000)).toBe(0.35)
	end)

	it("carries more with more Speed", function()
		expect(MovementRules.loadFactor(0, 40)).toBeCloseTo(0.6, DIGITS)
		expect(MovementRules.loadFactor(1000, 40)).toBeCloseTo(0.8, DIGITS)
	end)
end)

describe("MovementRules.walkFactor", function()
	it("multiplies by 1.4 while sprinting and takes 15 % off while restless", function()
		expect(MovementRules.walkFactor(pace(0, 0, true, false))).toBeCloseTo(1.4, DIGITS)
		expect(MovementRules.walkFactor(pace(0, 0, false, true))).toBeCloseTo(0.85, DIGITS)
	end)

	it("keeps the walk factor between 0.35 and 3", function()
		expect(MovementRules.walkFactor(pace(1e6, 0, true, false))).toBe(3)
		expect(MovementRules.walkFactor(pace(0, 1000, false, true))).toBe(0.35)
	end)
end)

-- `base` with the mud of decision D80.
local function inMud(base: MovementRules.Pace): MovementRules.Pace
	return {
		speed = base.speed,
		weight = base.weight,
		sprinting = base.sprinting,
		restless = base.restless,
		mud = true,
	}
end

describe("MovementRules.walkFactor in mud", function()
	it("takes 40 % of the pace in mud", function()
		-- Speed 2000 with 50 of weight walks at 2 × 5/6: well inside the range of the factor.
		local loaded = pace(2000, 50, false, false)
		local factor = MovementRules.walkFactor(loaded)

		expect(MovementRules.walkFactor(inMud(loaded))).toBeCloseTo(factor * 0.6, DIGITS)
	end)

	it("takes 40 % of the top speed, after the cap", function()
		-- A sprinter far above MaxFactor before the cap walks at 3; mud leaves 1.8, not 0.6 × 4.2.
		expect(MovementRules.walkFactor(inMud(pace(1e9, 0, true, false)))).toBeCloseTo(1.8, DIGITS)
	end)

	it("never slows a player in mud below 35 %", function()
		expect(MovementRules.walkFactor(inMud(pace(0, 1000, false, true)))).toBe(0.35)
	end)

	it("keeps the pace of a Pace without mud", function()
		local loaded = pace(2000, 50, true, true)
		local dry: MovementRules.Pace = {
			speed = 2000,
			weight = 50,
			sprinting = true,
			restless = true,
			mud = false,
		}

		expect(MovementRules.walkFactor(dry)).toBe(MovementRules.walkFactor(loaded))
		expect(MovementRules.walkFactor(loaded)).toBeCloseTo(2 * (5 / 6) * 1.4 * 0.85, DIGITS)
	end)
end)

describe("MovementRules.estimateSleep", function()
	it("estimates the Sleep left on arrival", function()
		expect(MovementRules.estimateSleep(0, 8, 1.8, 200)).toBeCloseTo(75.54, 2)
	end)

	it("slows down for the rest of the way once the beast turns restless", function()
		-- 10.4 studs/s for 303.3 studs until the bar reaches 30, then 8.84 studs/s for 36.7 more.
		expect(MovementRules.estimateSleep(0, 35, 2.4, 340)).toBeCloseTo(20.045, 3)
	end)

	it("keeps the whole bar for a beast already at the delivery zone", function()
		expect(MovementRules.estimateSleep(0, 70, 3.0, 0)).toBe(100)
	end)

	it("keeps the whole bar for a beast whose bar does not drain", function()
		expect(MovementRules.estimateSleep(0, 70, 0, 420)).toBe(100)
	end)
end)

describe("MovementRules.indicator", function()
	it("is reach above 30, tight above 0 and heavy otherwise", function()
		expect(MovementRules.indicator(0, 8, 1.8, 200)).toBe("reach")
		expect(MovementRules.indicator(0, 35, 2.4, 340)).toBe("tight")
		expect(MovementRules.indicator(0, 70, 3.0, 420)).toBe("heavy")
	end)

	it("turns a heavy beast into a lighter mark with more Speed (E13)", function()
		expect(MovementRules.indicator(0, 70, 3.0, 420)).toBe("heavy")
		expect(MovementRules.indicator(20000, 70, 3.0, 420)).toBe("reach")
	end)

	it("passes through tight on the way from heavy to reach (E13)", function()
		expect(MovementRules.indicator(1000, 70, 3.0, 420)).toBe("tight")
	end)

	it("turns Thundernap from heavy to tight and reach as Speed grows (E13)", function()
		-- Its weight and drain, from the middle of its band to the delivery zone of plot 4.
		expect(MovementRules.indicator(0, 70, 3.0, 439.6)).toBe("heavy")
		expect(MovementRules.indicator(700, 70, 3.0, 439.6)).toBe("tight")
		expect(MovementRules.indicator(1200, 70, 3.0, 439.6)).toBe("reach")
	end)
end)

describe("MovementRules.indicator of a large beast", function()
	it("brings a large Common home asleep at Speed 0", function()
		local band = Biomes.Meadow.Species[1]
		local common = BeastRegistry.get(band.species)
		expect(common.rarity).toBe("Common")
		local strip = WorldLayout.biome("Meadow")
		local z = -(strip.start + (band.from + band.to) / 2 * strip.length)
		local weight = SizeRules.weight(common.id, "Large")
		expect(weight).toBe(10)
		for _, index in { 1, 4 } do
			local home = WorldLayout.plot(index).delivery.center
			local studs = math.sqrt(home.x ^ 2 + (home.z - z) ^ 2)

			expect(MovementRules.indicator(0, weight, common.sleepDrain, studs)).toBe("reach")
		end
	end)
end)

describe("MovementRules speed cap", function()
	it("never walks above three times the base speed, with any Speed", function()
		expect(MovementRules.speedFactor(1e9) < 3).toBe(true)
		expect(MovementRules.walkFactor(pace(1e9, 0, true, false))).toBe(3)
	end)
end)

describe("MovementRules input", function()
	it("refuses a Speed that is negative or not finite", function()
		expectRefused("speed", function(speed)
			MovementRules.walkSpeed(speed)
		end)
	end)

	it("refuses a weight that is negative or not finite", function()
		expectRefused("weight", function(weight)
			MovementRules.loadFactor(0, weight)
		end)
	end)

	it("refuses a drain that is negative or not finite", function()
		expectRefused("drain", function(drain)
			MovementRules.estimateSleep(0, 8, drain, 200)
		end)
	end)

	it("refuses a distance that is negative or not finite", function()
		expectRefused("distance", function(distance)
			MovementRules.indicator(0, 8, 1.8, distance)
		end)
	end)
end)
