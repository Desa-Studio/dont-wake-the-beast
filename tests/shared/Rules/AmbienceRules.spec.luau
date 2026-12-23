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
