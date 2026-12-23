--!strict
-- Tests for BlockParts: how much ground the blocks of a drawing take.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)

local BlockTypes = require(ReplicatedStorage.Shared.Types.Block)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local WHITE = Color3.new(1, 1, 1)

describe("BlockParts.footprint", function()
	it("reaches as far over the ground as the farthest block, whatever its height", function()
		local blocks: { BlockTypes.Block } = {
			{ Name = "Body", Size = Vector3.new(2, 9, 4), Offset = Vector3.zero, Color = WHITE },
			{ Name = "Tail", Size = Vector3.one, Offset = Vector3.new(0, 0, -5), Color = WHITE },
		}
		expect(BlockParts.footprint(blocks)).toBeCloseTo(5.5, 4)
	end)

	it("measures a block as it is turned", function()
		local long: BlockTypes.Block = {
			Name = "Long",
			Size = Vector3.new(1, 1, 8),
			Offset = Vector3.zero,
			Color = WHITE,
			Tilt = Vector3.new(90, 0, 0),
		}
		expect(BlockParts.footprint({ long })).toBeCloseTo(0.5, 4)
	end)
end)
