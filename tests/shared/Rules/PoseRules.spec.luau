--!strict
-- Tests for PoseRules: what tells a pose apart from far away, and that no sole goes through the ground.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Poses = require(ReplicatedStorage.Shared.Config.Poses)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LEGS = { thigh = 0.8, shin = 1.1 }
local STEPS = 24
local TIRED = Poses.Tired

local function running(phase: number, effort: number, tired: number): Pose.Pose
	local pose = PoseRules.straight()
	PoseRules.run(pose, { phase = phase, effort = effort, tired = tired, legs = LEGS })
	return pose
end

local function pulling(phase: number, moving: number, load: number): Pose.Pose
	local pose = PoseRules.straight()
	PoseRules.pull(pose, { phase = phase, breath = 0, moving = moving, load = load, legs = LEGS })
	return pose
end

-- How far forward the back leans, and the head looks down, in degrees.
local function leanOf(pose: Pose.Pose): number
	local up = (pose.turns.Root.Rotation * pose.turns.Waist).UpVector
	return math.deg(math.atan2(-up.Z, up.Y))
end

local function headOf(pose: Pose.Pose): number
	local look = (pose.turns.Root.Rotation * pose.turns.Waist * pose.turns.Neck).LookVector
	return -math.deg(math.asin(look.Y))
end

-- Where the sole of the leg `side` is from the hips of somebody who stands.
local function soleOf(pose: Pose.Pose, side: "Left" | "Right"): Vector3
	local turns = pose.turns
	local hip = if side == "Left" then turns.LeftHip else turns.RightHip
	local knee = if side == "Left" then turns.LeftKnee else turns.RightKnee
	local thigh, shin = Vector3.new(0, -LEGS.thigh, 0), Vector3.new(0, -LEGS.shin, 0)
	return turns.Root * (hip * (thigh + knee * shin))
end

local function eachPhase(check: (phase: number) -> ())
	for at = 1, STEPS do
		check(4 * math.pi * at / STEPS)
	end
end

describe("PoseRules.effort", function()
	it("grows with the Speed from nothing and never passes 1", function()
		expect(PoseRules.effort(0)).toBe(0)
		expect(PoseRules.effort(2000)).toBeCloseTo(0.5, 5)
		expect(PoseRules.effort(1e9)).toBeLessThan(1)
	end)
end)

describe("PoseRules.load", function()
	it("is nothing with empty hands and 1 for a weight that stops its carrier", function()
		expect(PoseRules.load(0, 0)).toBe(0)
		expect(PoseRules.load(0, 1e6)).toBeCloseTo(1, 5)
		expect(PoseRules.load(5000, 40)).toBeLessThan(PoseRules.load(0, 40))
	end)
end)

describe("PoseRules.tired", function()
	it("comes after a while", function()
		expect(PoseRules.tired(TIRED.From)).toBe(0)
		expect(PoseRules.tired((TIRED.From + TIRED.Full) / 2)).toBeCloseTo(0.5, 5)
		expect(PoseRules.tired(TIRED.Full)).toBe(1)
	end)

	it("goes for a moment every so often, and comes back", function()
		local wind = TIRED.Full + TIRED.WindEvery - TIRED.WindSeconds / 2

		expect(PoseRules.tired(wind)).toBeCloseTo(0, 5)
		expect(PoseRules.tired(TIRED.Full + TIRED.WindEvery)).toBeCloseTo(1, 5)
	end)
end)

describe("PoseRules.run", function()
	it("leans more and steps faster with more effort", function()
		expect(leanOf(running(0, 1, 0))).toBeGreaterThan(leanOf(running(0, 0, 0)) + 20)
		expect(PoseRules.runCadence(1, 0)).toBeGreaterThan(2 * PoseRules.runCadence(0, 0))
	end)

	it("never puts a sole through the ground, and always has one near it", function()
		local ground = -(LEGS.thigh + LEGS.shin)
		for _, effort in { 0, 0.5, 1 } do
			eachPhase(function(phase)
				local pose = running(phase, effort, 0)
				local lowest = math.min(soleOf(pose, "Left").Y, soleOf(pose, "Right").Y)
				expect(lowest).toBeGreaterThan(ground - 0.02)
				expect(lowest).toBeLessThan(ground + 0.45)
			end)
		end
	end)

	it("has one leg forward while the other is back", function()
		local pose = running(math.pi / 2, 0.5, 0)

		expect(soleOf(pose, "Left").Z).toBeLessThan(-0.5)
		expect(soleOf(pose, "Right").Z).toBeGreaterThan(0.5)
	end)

	it("pumps each arm against its leg", function()
		local pose = running(math.pi / 2, 0.5, 0)

		local left = pose.turns.LeftShoulder * Vector3.new(0, -1, 0)
		local right = pose.turns.RightShoulder * Vector3.new(0, -1, 0)
		expect(left.Z).toBeGreaterThan(0.3)
		expect(right.Z).toBeLessThan(-0.3)
	end)

	it("hangs the head and slows down once tired", function()
		expect(headOf(running(0, 0.5, 1))).toBeGreaterThan(headOf(running(0, 0.5, 0)) + 15)
		expect(PoseRules.runCadence(0.5, 1)).toBeLessThan(PoseRules.runCadence(0.5, 0))
	end)
end)

describe("PoseRules.pull", function()
	it("keeps both hands on the handle, walking and at rest", function()
		for _, moving in { 0, 1 } do
			local hands = assert(pulling(1, moving, 0.5).hands, "the hands are free")
			expect(hands.right).toBe(Poses.Pull.Handle)
			expect(hands.left).toBe(Poses.Pull.Handle * Vector3.new(-1, 1, 1))
		end
	end)

	it("leans more the heavier the cart is, and stands up to rest", function()
		local empty, full = leanOf(pulling(0, 1, 0)), leanOf(pulling(0, 1, 1))

		expect(full).toBeGreaterThan(empty + 10)
		expect(leanOf(pulling(0, 0, 1))).toBeLessThan(empty)
	end)

	it("takes shorter steps with a load", function()
		expect(PoseRules.pullCadence(16, 1)).toBeGreaterThan(PoseRules.pullCadence(16, 0))
		expect(PoseRules.pullCadence(0, 1)).toBe(0)
		expect(PoseRules.pullCadence(1000, 1)).toBe(Poses.Pull.MaxCadence)
	end)

	it("keeps the legs still at rest", function()
		local one, other = pulling(1, 0, 1), pulling(2.5, 0, 1)

		expect((soleOf(one, "Left") - soleOf(other, "Left")).Magnitude).toBeLessThan(1e-3)
	end)

	it("never puts a sole through the ground", function()
		eachPhase(function(phase)
			for _, load in { 0, 1 } do
				local pose = pulling(phase, 1, load)
				local lowest = math.min(soleOf(pose, "Left").Y, soleOf(pose, "Right").Y)
				expect(lowest).toBeGreaterThan(-(LEGS.thigh + LEGS.shin) - 0.02)
			end
		end)
	end)
end)

describe("PoseRules.advance", function()
	it("goes round without a jump", function()
		local phase = PoseRules.advance(4 * math.pi - 0.1, 1, 0.1)

		expect(phase).toBeCloseTo(0.2 * math.pi - 0.1, 5)
	end)
end)
