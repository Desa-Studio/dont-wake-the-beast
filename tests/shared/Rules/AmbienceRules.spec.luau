--!strict
-- Tests for AmbienceRules: every stage has a light and the base keeps the one of the place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("AmbienceRules", function()
	it("gives each stage its light from its gate to its end", function()
		for _, biome in WorldLayout.biomes() do
			local strip = WorldLayout.biome(biome)
			expect(AmbienceRules.stageAt(-strip.start)).toBe(biome)
			expect(AmbienceRules.stageAt(-(strip.start + strip.length - 1))).toBe(biome)
			expect({ biome, Ambience.Stages[biome] ~= nil }).toEqual({ biome, true })
		end
	end)

	it("has no stage in the base nor past the end of the map", function()
		local bounds = WorldLayout.bounds()
		expect(AmbienceRules.stageAt(0)).toBeNil()
		expect(AmbienceRules.stageAt(-59)).toBeNil()
		expect(AmbienceRules.stageAt(bounds.center.z - bounds.size.z / 2 - 1)).toBeNil()
	end)

	it("goes evenly from one light to another", function()
		local from, to = Ambience.Stages.Meadow, Ambience.Stages.Canyon
		local half = AmbienceRules.between(from, to, 0.5)
		expect(half.Brightness).toBeCloseTo((from.Brightness + to.Brightness) / 2, 6)
		expect(half.Air.R).toBeCloseTo((from.Air.R + to.Air.R) / 2, 6)
		expect(AmbienceRules.between(from, to, 1).ClockTime).toBeCloseTo(to.ClockTime, 6)
	end)
end)

describe("AmbienceRules.under", function()
	it("takes the hour and the sky of the night halfway", function()
		local light, night = Ambience.Stages.Meadow, Ambience.Night
		local before = AmbienceRules.under(light, night, 0.49)
		expect({ before.ClockTime, before.Sky, before.Stars }).toEqual({
			light.ClockTime,
			light.Sky,
			light.Stars,
		})
		local after = AmbienceRules.under(light, night, 0.5)
		expect({ after.ClockTime, after.Sky, after.Stars }).toEqual({
			night.ClockTime,
			night.Sky,
			night.Stars,
		})
	end)

	it("never touches the hour nor the sky with a light that keeps them", function()
		local light = Ambience.Stages.Volcano
		local storm = table.clone(Ambience.Stages.Frost) :: any
		storm.KeepsSky = true
		for share = 0, 1, 0.1 do
			local under = AmbienceRules.under(light, storm, share)
			expect(under.ClockTime).toBe(light.ClockTime)
			expect(under.Sky).toBe(light.Sky)
			expect(under.Stars).toBe(light.Stars)
		end
		expect(AmbienceRules.under(light, storm, 1).Haze).toBeCloseTo(storm.Haze, 6)
	end)
end)
