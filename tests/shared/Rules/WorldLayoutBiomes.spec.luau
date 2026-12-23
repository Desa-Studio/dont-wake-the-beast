--!strict
-- Tests for WorldLayout's biomes: the strips one after the other in Config/World.BiomeOrder, the
-- biome that holds a z and the gate at the near edge of each biome after the first (D78).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Config = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A world whose Canyon was cut (plan-s5.md, risks): Meadow and a Swamp as long as Meadow.
local WITHOUT_CANYON: { [string]: Biomes.BiomeConfig } = {
	Meadow = Biomes.Meadow,
	Swamp = Biomes.Meadow,
}

describe("WorldLayout biomes", function()
	it("has five biomes, of 400 studs each, from Meadow to Volcano", function()
		local starts = {}
		for index, name in WorldLayout.biomes() do
			starts[index] = { name, WorldLayout.biome(name).start }
		end

		expect(starts).toEqual({
			{ "Meadow", 60 },
			{ "Swamp", 460 },
			{ "Canyon", 860 },
			{ "Frost", 1260 },
			{ "Volcano", 1660 },
		})
		expect(WorldLayout.biomes()).toEqual(Biome.Names)
	end)

	it("lays the biomes one after the other in BiomeOrder", function()
		local swamp = WorldLayout.biome("Swamp")
		local bounds = WorldLayout.bounds(WITHOUT_CANYON)

		expect(swamp.start).toBe(460)
		expect(swamp.length).toBe(Biomes.Swamp.Length)
		expect(swamp.width).toBe(WorldLayout.biome("Meadow").width)
		expect(WorldLayout.biomes(WITHOUT_CANYON)).toEqual({ "Meadow", "Swamp" })
		expect(bounds.center.z - bounds.size.z / 2).toBe(-860)
		expect(bounds.center.z + bounds.size.z / 2).toBe(Config.PlotDepth)
	end)

	it("leaves out of the order a biome that Config.Biomes lacks", function()
		expect(WorldLayout.biomes({ Meadow = Biomes.Meadow })).toEqual({ "Meadow" })
		expect(function()
			WorldLayout.biome("Swamp", { Meadow = Biomes.Meadow })
		end).toThrow("Swamp")
	end)

	it("knows which biome holds a z", function()
		expect(WorldLayout.biomeAt(-100)).toBe("Meadow")
		expect(WorldLayout.biomeAt(-500)).toBe("Swamp")
		expect(WorldLayout.biomeAt(-460)).toBe("Swamp")
		expect(WorldLayout.biomeAt(0)).toBeNil()
		expect(WorldLayout.biomeAt(-30)).toBeNil()
		expect(WorldLayout.biomeAt(-900, WITHOUT_CANYON)).toBeNil()
	end)
end)

describe("WorldLayout.gate", function()
	it("puts the Swamp gate at the near edge of Swamp, across the whole field", function()
		local swamp = WorldLayout.biome("Swamp")
		local gate = WorldLayout.gate("Swamp")

		expect(gate.center.x).toBe(0)
		expect(gate.size.x).toBe(swamp.width)
		expect(gate.size.z > 0).toBe(true)
		-- Its near face is the edge of Swamp: the gate stands wholly inside Swamp.
		expect(gate.center.z + gate.size.z / 2).toBe(-swamp.start)
		expect(WorldLayout.biomeAt(gate.center.z)).toBe("Swamp")
	end)

	it("refuses the gate of the first biome", function()
		expect(function()
			WorldLayout.gate("Meadow")
		end).toThrow("Meadow")
	end)
end)
