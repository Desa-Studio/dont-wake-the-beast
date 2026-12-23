--!strict
-- Tests for WorldLayout.walls: they close the whole edge of the map and stand outside it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A world whose Canyon was cut (plan-s5.md, risks): Meadow and a Swamp as long as Meadow.
local WITHOUT_CANYON: { [string]: Biomes.BiomeConfig } = {
	Meadow = Biomes.Meadow,
	Swamp = Biomes.Meadow,
}

-- The corners of the map, one after the other all the way round, for a map that ends at `far`.
local function outline(far: number): { WorldLayout.Point }
	return {
		{ x = 184, z = 50 },
		{ x = 184, z = -60 },
		{ x = 100, z = -60 },
		{ x = 100, z = far },
		{ x = -100, z = far },
		{ x = -100, z = -60 },
		{ x = -184, z = -60 },
		{ x = -184, z = 50 },
	}
end

-- The points of the edge that no wall of `walls` holds, half a stud apart.
local function gaps(corners: { WorldLayout.Point }, walls: { WorldLayout.Zone }): { string }
	local found = {}
	for index, from in corners do
		local to = corners[index % #corners + 1]
		local length = math.abs(to.x - from.x) + math.abs(to.z - from.z)
		for step = 0, length * 2 do
			local share = step / (length * 2)
			local point = {
				x = from.x + (to.x - from.x) * share,
				z = from.z + (to.z - from.z) * share,
			}
			if ZoneRules.isClear(point, walls) then
				table.insert(found, `{point.x}, {point.z}`)
			end
		end
	end
	return found
end

describe("WorldLayout.walls", function()
	it("closes the whole edge of the map, its shoulders too, with eight walls", function()
		local walls = WorldLayout.walls(2)
		expect(#walls).toBe(8)
		expect(gaps(outline(-1260), walls)).toEqual({})
	end)

	it("closes a world without Canyon where Swamp ends", function()
		local walls = WorldLayout.walls(2, WITHOUT_CANYON)
		expect(#walls).toBe(8)
		expect(gaps(outline(-860), walls)).toEqual({})
	end)

	it("stands wholly outside the ground a player walks on", function()
		for _, wall in WorldLayout.walls(2) do
			for _, ground in { WorldLayout.base(), WorldLayout.stages() } do
				local overX = (wall.size.x + ground.size.x) / 2
					- math.abs(wall.center.x - ground.center.x)
				local overZ = (wall.size.z + ground.size.z) / 2
					- math.abs(wall.center.z - ground.center.z)
				expect(math.min(overX, overZ) <= 1e-9).toBe(true)
			end
		end
	end)
end)
