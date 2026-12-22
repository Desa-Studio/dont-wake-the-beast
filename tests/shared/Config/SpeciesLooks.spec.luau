--!strict
-- Tests for Config/SpeciesLooks: every species is drawn as itself, lying on the ground, with a
-- neon accent, and a Legendary stands out from the rest by its size and its gold (R001-T069).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local SpeciesLooks = require(ReplicatedStorage.Shared.Config.SpeciesLooks)
local ValidateWorld = require(ReplicatedStorage.Shared.Config.ValidateWorld)
local BlockTypes = require(ReplicatedStorage.Shared.Types.Block)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The ground under a beast, from the middle of the server's body, and how far off it a block may be.
local GROUND = -1
local SLACK = 0.3
-- What a phone can draw of one beast, however rare it is.
local MOST_BLOCKS = 30

type Block = BlockTypes.Block

-- How far `block` reaches from its middle along each axis, turned as it is.
local function reach(block: Block): Vector3
	local tilt = block.Tilt or Vector3.zero
	local turn = CFrame.fromOrientation(math.rad(tilt.X), math.rad(tilt.Y), math.rad(tilt.Z))
	local half = block.Size / 2
	local x, y, z = turn.XVector * half.X, turn.YVector * half.Y, turn.ZVector * half.Z
	return x:Abs() + y:Abs() + z:Abs()
end

-- The lowest and the highest corner of a look.
local function boundsOf(look: SpeciesLooks.SpeciesLook): (Vector3, Vector3)
	local low = Vector3.new(math.huge, math.huge, math.huge)
	local high = -low
	for _, block in look.Blocks do
		local half = reach(block)
		low = low:Min(block.Offset - half)
		high = high:Max(block.Offset + half)
	end
	return low, high
end

-- The species that are drawn with their blocks: those without a creature of their own.
local function drawnWithBlocks(): { string }
	local ids = {}
	for _, species in ValidateWorld.allSpecies() do
		if Creatures[species.id] == nil then
			table.insert(ids, species.id)
		end
	end
	return ids
end

describe("SpeciesLooks", function()
	it("has a look for every species of the registry", function()
		for _, species in ValidateWorld.allSpecies() do
			expect({ species.id, SpeciesLooks[species.id] ~= nil }).toEqual({ species.id, true })
		end
		expect(BeastLook.Species).toBe(SpeciesLooks)
	end)

	it("gives each one a neon block in its accent and few enough blocks", function()
		for id, look in SpeciesLooks do
			local glows = false
			for _, block in look.Blocks do
				glows = glows
					or (block.Material == Enum.Material.Neon and block.Color == look.Accent)
			end
			expect({ id, glows, #look.Blocks <= MOST_BLOCKS }).toEqual({ id, true, true })
		end
	end)

	it("lays each one on the ground, neither sunk nor floating", function()
		for _, id in drawnWithBlocks() do
			local low = boundsOf(SpeciesLooks[id])
			expect({ id, math.abs(low.Y - GROUND) <= SLACK }).toEqual({ id, true })
		end
	end)

	it("makes every Legendary bigger than any other beast, and golden", function()
		local biggest, smallest = 0, math.huge
		for _, species in ValidateWorld.allSpecies() do
			local look = SpeciesLooks[species.id]
			local low, high = boundsOf(look)
			local size = high - low
			local volume = size.X * size.Y * size.Z
			if species.rarity == "Legendary" then
				smallest = math.min(smallest, volume)
				local hue = look.Blocks[1].Color:ToHSV()
				expect({ species.id, hue > 0.08 and hue < 0.16 }).toEqual({ species.id, true })
			else
				biggest = math.max(biggest, volume)
			end
		end
		expect(smallest > biggest).toBe(true)
	end)
end)
