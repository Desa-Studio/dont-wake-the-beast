--!strict
-- Tests for HoldRules: where a carried beast and the hands that hold it go, from the middle of its
-- carrier.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local HoldRules = require(ReplicatedStorage.Shared.Rules.HoldRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local function expectNear(actual: Vector3, wanted: Vector3)
	expect(actual.X).toBeCloseTo(wanted.X, 4)
	expect(actual.Y).toBeCloseTo(wanted.Y, 4)
	expect(actual.Z).toBeCloseTo(wanted.Z, 4)
end

describe("HoldRules.pose", function()
	it("holds a normal beast against the chest", function()
		local hold = HoldRules.pose(Vector3.new(3, 2, 4))

		expectNear(hold.beast.Position, Vector3.new(0, 0.8, -1.7))
		-- It lies across the chest: its length goes from one side of the carrier to the other.
		expect(math.abs(hold.beast.LookVector.X)).toBeCloseTo(1, 4)
		expect(hold.beast.UpVector.Y).toBeCloseTo(1, 4)
	end)

	it("moves a large one out and up", function()
		local hold = HoldRules.pose(Vector3.new(3.75, 2.5, 5))

		expectNear(hold.beast.Position, Vector3.new(0, 1.05, -2.075))
	end)

	it("puts both hands under the belly", function()
		local hold = HoldRules.pose(Vector3.new(3, 2, 4))

		expectNear(hold.left, Vector3.new(-1.1, -0.2, -1.4))
		expectNear(hold.right, Vector3.new(1.1, -0.2, -1.4))
	end)

	it("never puts a beast inside the chest", function()
		local look = BeastLook.Hold
		for width = 1, 8 do
			local hold = HoldRules.pose(Vector3.new(width, 2, 4))
			local back = hold.beast.Position.Z + width / 2
			expect(back <= -(look.BodyDepth - look.Overlap) + 1e-4).toBe(true)
		end
	end)
end)

describe("HoldRules.share", function()
	local ROOM = Vector3.new(4, 3, 6)

	it("leaves alone what fits even when large", function()
		expect(HoldRules.share(Vector3.new(3, 2, 4), ROOM, 1.25)).toBe(1)
	end)

	it("has the largest one of a kind take the room, along the side that is short of it", function()
		local size = Vector3.new(4, 2, 4)

		expect(HoldRules.share(size, ROOM, 1.25)).toBeCloseTo(0.8, 5)
		-- Already the largest: it takes the room as it is.
		expect(HoldRules.share(size, ROOM, 1)).toBe(1)
		expect(HoldRules.share(size * 2, ROOM, 1)).toBeCloseTo(0.5, 5)
	end)

	it("does nothing to a beast without a size", function()
		expect(HoldRules.share(Vector3.zero, ROOM, 1.25)).toBe(1)
	end)
end)

describe("HoldRules.aim", function()
	it("turns an arm at its shoulder until its end points at the target", function()
		-- The left shoulder of an R6 avatar, whose joint is turned a quarter round.
		local shoulder = CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, math.rad(-90), 0)
		local tip = Vector3.new(0, -1.5, -0.5)
		local target = Vector3.new(-1.1, -0.2, -1.4)

		local turned = shoulder * HoldRules.aim(shoulder, tip, target) * tip

		local wanted = (target - shoulder.Position).Unit
		expectNear((turned - shoulder.Position).Unit, wanted)
	end)
end)
