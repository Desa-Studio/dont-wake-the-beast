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

	it("closes every biome with an edge that reads as one and fits in the wall", function()
		for name, look in BiomeLooks do
			expect({ name, #look.Edge.Prefabs >= 2 }).toEqual({ name, true })
			for _, prefab in look.Edge.Prefabs do
				local top, low, high, longest = 0, math.huge, -math.huge, 0
				for _, block in prefab.Blocks do
					top = math.max(top, block.Offset.Y + block.Size.Y / 2)
					low = math.min(low, block.Offset.X - block.Size.X / 2)
					high = math.max(high, block.Offset.X + block.Size.X / 2)
					longest = math.max(longest, block.Size.Y, block.Size.Z)
				end
				-- Seen from afar, low enough to see over, inside the 2 studs of the wall and long
				-- enough to touch the next piece.
				expect({ name, top >= 1.5 and top <= 4 }).toEqual({ name, true })
				expect({ name, low >= -1.01 and high <= 1.01 }).toEqual({ name, true })
				expect({ name, longest >= look.Edge.Length }).toEqual({ name, true })
			end
		end
	end)
end)
