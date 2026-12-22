--!strict
-- Tests for Character: where a character stands, which a dead one does not.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Character = require(ReplicatedStorage.Shared.Infra.Character)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local HERE = Vector3.new(4, 5, 6)

-- The root of a character whose Humanoid has `health`, or that has no Humanoid without one.
local function rootOf(health: number?): BasePart
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Position = HERE
	root.Parent = model
	if health then
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		humanoid.Health = health
	end
	return root
end

describe("Character.livingPosition", function()
	it("tells where a living character stands", function()
		expect(Character.livingPosition(rootOf(1))).toEqual(HERE)
	end)

	it("is nil for a dead character, though its root is still in the world", function()
		expect(Character.livingPosition(rootOf(0))).toBeNil()
	end)

	it("is nil without a root, a model or a Humanoid", function()
		local loose = Instance.new("Part")

		expect(Character.livingPosition(nil)).toBeNil()
		expect(Character.livingPosition(loose)).toBeNil()
		expect(Character.livingPosition(rootOf(nil))).toBeNil()
	end)
end)
