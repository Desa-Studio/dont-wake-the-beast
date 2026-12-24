--!strict
-- Tests for SneakRules: who tiptoes and who asks for silence, and how their bodies are held.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Poses = require(ReplicatedStorage.Shared.Config.Poses)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local SneakRules = require(ReplicatedStorage.Shared.Rules.SneakRules)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)
local Soles = require(ReplicatedStorage.Tests.shared.Rules.Soles)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LEGS, STIFF = { thigh = 0.8, shin = 1.1 }, { thigh = 2, shin = 0 }
local SNEAK = Poses.Sneak

local function sneaking(phase: number, moving: number, legs: Pose.Legs): Pose.Pose
	local pose = PoseRules.straight()
	SneakRules.sneak(pose, { phase = phase, seconds = 1, moving = moving, legs = legs })
	return pose
end

local function hushed(legs: Pose.Legs): Pose.Pose
	local pose = PoseRules.straight()
	SneakRules.hush(pose, { phase = 0, seconds = 1, moving = 0, legs = legs })
	return pose
end

-- How far forward the back leans, in degrees.
local function leanOf(pose: Pose.Pose): number
	local up = (pose.turns.Root.Rotation * pose.turns.Waist).UpVector
	return math.deg(math.atan2(-up.Z, up.Y))
end

describe("SneakRules.sneaks", function()
	it("starts under 25 studs of a sleeping beast", function()
		expect(SneakRules.sneaks(false, 24, 10, 16)).toBe(true)
		expect(SneakRules.sneaks(false, 26, 10, 16)).toBe(false)
	end)

	it("goes on until 28 studs, so that it does not flicker on the edge", function()
		expect(SneakRules.sneaks(true, 27, 10, 16)).toBe(true)
		expect(SneakRules.sneaks(true, 29, 10, 16)).toBe(false)
	end)

	it("never holds for who runs faster than they walk", function()
		expect(SneakRules.sneaks(true, 5, 16, 16)).toBe(true)
		expect(SneakRules.sneaks(true, 5, 16 * 1.4, 16)).toBe(false)
	end)
end)

describe("SneakRules.hushes", function()
	it("asks for silence after two seconds still, for a while", function()
		expect(SneakRules.hushes(1.9)).toBe(false)
		expect(SneakRules.hushes(2)).toBe(true)
		expect(SneakRules.hushes(2 + SNEAK.HushSeconds + 0.1)).toBe(false)
	end)

	it("asks again every so often", function()
		expect(SneakRules.hushes(2 + SNEAK.HushEvery + 0.1)).toBe(true)
	end)
end)

describe("SneakRules.sneak", function()
	it("crouches and leans forward", function()
		local pose = sneaking(0, 1, LEGS)

		expect(leanOf(pose)).toBeGreaterThan(10)
		expect(leanOf(sneaking(0, 1, STIFF))).toBeGreaterThan(10)
		expect(pose.body).toBe(1)
		expect(pose.legs).toBe(1)
	end)

	it("is on the tips of the toes: the heels are up all the step", function()
		for step = 0, 11 do
			local turns = sneaking(step * math.pi / 6, 1, LEGS).turns
			for _, side in { "Left", "Right" } do
				local hip = if side == "Left" then turns.LeftHip else turns.RightHip
				local knee = if side == "Left" then turns.LeftKnee else turns.RightKnee
				local ankle = if side == "Left" then turns.LeftAnkle else turns.RightAnkle
				local toes = (turns.Root.Rotation * hip * knee * ankle).LookVector
				expect(toes.Y).toBeLessThan(-0.1)
			end
		end
	end)

	it("keeps the lower foot by the ground, whatever the legs", function()
		for _, legs in { LEGS, STIFF } do
			for step = 0, 11 do
				local low = Soles.lowest(sneaking(step * math.pi / 6, 1, legs), legs)
				expect(math.abs(low)).toBeLessThan(0.35)
			end
		end
	end)

	it("does not step while standing", function()
		local a, b = sneaking(0, 0, LEGS), sneaking(1.5, 0, LEGS)

		expect(a.turns.LeftHip:FuzzyEq(b.turns.LeftHip, 1e-4)).toBe(true)
	end)
end)

describe("SneakRules.cadence", function()
	it("gives no steps to who stands and never more than a body can make", function()
		expect(SneakRules.cadence(0)).toBe(0)
		expect(SneakRules.cadence(200)).toBe(SNEAK.MaxCadence)
	end)
end)

describe("SneakRules.hush", function()
	it("has a hand at the lips, which walking takes away", function()
		expect(hushed(LEGS).lips).toBe(true)
		expect(hushed(STIFF).lips).toBe(true)
		expect(sneaking(0, 1, LEGS).lips).toBe(false)
	end)
end)

describe("SneakRules.shown", function()
	it("shows half of the gesture to who asked for less motion", function()
		expect(SneakRules.shown(1, false)).toBe(1)
		expect(SneakRules.shown(1, true)).toBe(0.5)
		expect(SneakRules.shown(0.2, true)).toBe(0.1)
	end)
end)
