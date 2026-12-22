--!strict
-- Tests for BiomeLooks: every biome is dressed, and nothing that grows in a strip hides a beast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local DecorRules = require(ReplicatedStorage.Shared.Rules.DecorRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("BiomeLooks", function()
	it("dresses every biome of the map", function()
		for _, name in WorldLayout.biomes() do
			local look = assert(BiomeLooks[name], `expected a look for {name}`)
			expect({ #look.Field > 0, #look.Border > 0, #look.RockColors > 0 }).toEqual({
				true,
				true,
				true,
			})
			expect(table.isfrozen(look.Field[1].Prefabs[1].Blocks)).toBe(true)
		end
	end)

	it("grows nothing in a strip that could hide a sleeping beast", function()
		for name, look in BiomeLooks do
			for _, scatter in look.Field do
				for _, prefab in scatter.Prefabs do
					for _, block in prefab.Blocks do
						local hides = DecorRules.hides(block, scatter.Scale[1])
							or DecorRules.hides(block, scatter.Scale[2])
						expect({ name, block.Name, hides }).toEqual({ name, block.Name, false })
					end
				end
			end
		end
	end)
end)
