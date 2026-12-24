--!strict
-- Tests for GaitRules: the legs hold the body as high as they reach, with knees and without.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GaitRules = require(ReplicatedStorage.Shared.Rules.GaitRules)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)
local Soles = require(ReplicatedStorage.Tests.shared.Rules.Soles)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local JOINTED, STIFF = { thigh = 0.8, shin = 1.1 }, { thigh = 2, shin = 0 }

-- Somebody who stands with the legs bent by 45 degrees.
local function crouched(legs: Pose.Legs): Pose.Pose
	local pose = PoseRules.straight()
	GaitRules.walk(pose, {
		phase = 0,
		gait = { swing = 0, flex = 0, bend = math.rad(45) },
		legs = legs,
		hips = CFrame.identity,
		up = 0,
	})
	return pose
end

describe("GaitRules.advance", function()
	it("goes round without a jump", function()
		local phase = GaitRules.advance(4 * math.pi - 0.1, 1, 0.1)

		expect(phase).toBeCloseTo(0.2 * math.pi - 0.1, 5)
	end)
end)

describe("GaitRules.mix", function()
	it("goes from the first number to the second", function()
		expect(GaitRules.mix({ 2, 6 }, 0)).toBe(2)
		expect(GaitRules.mix({ 2, 6 }, 0.5)).toBe(4)
		expect(GaitRules.mix({ 2, 6 }, 1)).toBe(6)
	end)
end)

describe("GaitRules.walk", function()
	it("lowers the body with both soles on the ground when the knees bend", function()
		local pose = crouched(JOINTED)

		expect(pose.turns.Root.Y).toBeLessThan(-0.3)
		expect(Soles.of(pose, "Left", JOINTED).Y).toBeCloseTo(-1.9, 4)
		expect(Soles.of(pose, "Right", JOINTED).Y).toBeCloseTo(-1.9, 4)
	end)

	it("lowers a body without knees with one leg in front of the other", function()
		local pose = crouched(STIFF)
		local left, right = Soles.of(pose, "Left", STIFF), Soles.of(pose, "Right", STIFF)

		expect(pose.turns.Root.Y).toBeLessThan(-0.3)
		expect(left.Y).toBeCloseTo(-2, 4)
		expect(right.Y).toBeCloseTo(-2, 4)
		expect(math.abs(left.Z - right.Z)).toBeGreaterThan(1)
	end)
end)

describe("GaitRules.pump", function()
	it("brings an arm forward and out to its own side", function()
		local pose = PoseRules.straight()
		for _, side in { -1, 1 } do
			GaitRules.pump(pose, side, { swing = math.rad(60), out = math.rad(10), elbow = 0 })
		end

		local left = pose.turns.LeftShoulder * Vector3.new(0, -1, 0)
		local right = pose.turns.RightShoulder * Vector3.new(0, -1, 0)
		expect(left.Z).toBeLessThan(-0.7)
		expect(right.Z).toBeLessThan(-0.7)
		expect(left.X).toBeLessThan(-0.1)
		expect(right.X).toBeGreaterThan(0.1)
	end)
end)
