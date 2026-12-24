--!strict
-- Tests for BearerRules: a light and a heavy beast are not held alike, and what is done around one starts
-- and ends where it should.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Poses = require(ReplicatedStorage.Shared.Config.Poses)
local BearerRules = require(ReplicatedStorage.Shared.Rules.BearerRules)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local Pose = require(ReplicatedStorage.Shared.Types.Pose)
local Soles = require(ReplicatedStorage.Tests.shared.Rules.Soles)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LEGS, STIFF = { thigh = 0.8, shin = 1.1 }, { thigh = 2, shin = 0 }
local HANDS = { left = Vector3.new(-1.1, -0.2, -1.4), right = Vector3.new(1.1, -0.2, -1.4) }
local GRIP = { hands = HANDS, sway = CFrame.identity }
local CARRY, MOMENTS = Poses.Carry, Poses.Moments

-- What differs from somebody who has stood with a light beast for a while.
type Change = {
	phase: number?,
	seconds: number?,
	moving: number?,
	load: number?,
	rocking: number?,
	calm: number?,
	legs: Pose.Legs?,
}

local function carrying(change: Change): (Pose.Pose, CFrame)
	local pose = PoseRules.straight()
	local sway = BearerRules.carry(pose, {
		phase = change.phase or 0,
		seconds = change.seconds or 2,
		moving = change.moving or 0,
		load = change.load or 0,
		rocking = change.rocking or 0,
		calm = change.calm or 0,
		hands = HANDS,
		legs = change.legs or LEGS,
	})
	return pose, sway
end

local function momentAt(seconds: number, moving: number, legs: Pose.Legs?): BearerRules.Moment
	return { seconds = seconds, moving = moving, legs = legs or LEGS }
end

-- How far forward the back leans, in degrees.
local function leanOf(pose: Pose.Pose): number
	local up = (pose.turns.Root.Rotation * pose.turns.Waist).UpVector
	return math.deg(math.atan2(-up.Z, up.Y))
end

local function handsOf(pose: Pose.Pose): Pose.Hands
	return assert(pose.hands, "the hands are free")
end

describe("BearerRules.carry", function()
	it("leaves the walk of the avatar alone with a light beast", function()
		local pose, sway = carrying({ moving = 1 })

		expect(pose.body).toBe(0)
		expect(pose.legs).toBe(0)
		expect(sway:FuzzyEq(CFrame.identity, 1e-4)).toBe(true)
		expect(handsOf(pose).left:FuzzyEq(HANDS.left, 1e-4)).toBe(true)
	end)

	it("arches the back and bends the legs under a heavy one, held lower", function()
		local pose, sway = carrying({ load = 1 })

		expect(pose.body).toBe(1)
		expect(leanOf(pose)).toBeLessThan(-15)
		expect(pose.turns.Root.Y).toBeLessThan(-0.05)
		expect(sway.Y).toBeLessThan(-0.2)
	end)

	it("takes shorter steps with a heavy one", function()
		expect(BearerRules.cadence(12, 1)).toBeGreaterThan(BearerRules.cadence(12, 0))
		expect(BearerRules.cadence(0, 1)).toBe(0)
	end)
end)

describe("BearerRules.carry around the beast", function()
	it("lifts the beast off the ground and ends where it is held", function()
		local _, low = carrying({ seconds = 0 })
		local _, high = carrying({ seconds = CARRY.LiftSeconds })

		expect(low.Y).toBeCloseTo(-CARRY.LiftDrop, 4)
		expect(high.Y).toBeCloseTo(0, 4)
	end)

	it("rocks the beast from side to side, with the hands on it", function()
		local left, toLeft = carrying({ rocking = -1, calm = 1 })
		local _, toRight = carrying({ rocking = 1, calm = 1 })

		expect(toLeft.X).toBeLessThan(-0.1)
		expect(toRight.X).toBeGreaterThan(0.1)
		expect(handsOf(left).left:FuzzyEq(toLeft * HANDS.left, 1e-4)).toBe(true)
	end)

	it("never puts a sole through the ground", function()
		for _, legs in { LEGS, STIFF } do
			for at = 1, 12 do
				for _, moving in { 0, 1 } do
					local pose = carrying({
						phase = at * math.pi / 6,
						load = 1,
						moving = moving,
						legs = legs,
					})
					-- The legs of a heavy load are apart, so they reach a little less.
					expect(Soles.lowest(pose, legs)).toBeGreaterThan(-0.02)
				end
			end
		end
	end)
end)

describe("BearerRules.catch", function()
	it("crouches with both hands low in front, with every kind of legs", function()
		for _, legs in { LEGS, STIFF } do
			local pose = PoseRules.straight()

			BearerRules.catch(pose, momentAt(0.3, 0, legs))

			expect(pose.turns.Root.Y).toBeLessThan(-0.3)
			expect(leanOf(pose)).toBeGreaterThan(25)
			expect(handsOf(pose).right.Y).toBeLessThan(-0.8)
			expect(Soles.lowest(pose, legs)).toBeGreaterThan(-0.02)
		end
	end)

	it("leaves the legs to the animation of who walks", function()
		local pose = PoseRules.straight()

		BearerRules.catch(pose, momentAt(0.3, 1))

		expect(pose.legs).toBe(0)
		expect(pose.turns.Root.Position:FuzzyEq(Vector3.zero, 1e-4)).toBe(true)
	end)
end)

describe("BearerRules.putDown", function()
	it("takes the beast from the hands to the ground, and stands up again", function()
		local pose = PoseRules.straight()

		local first = BearerRules.putDown(pose, momentAt(0, 0), GRIP)
		expect(first.Y).toBeCloseTo(0, 4)
		expect(handsOf(pose).left:FuzzyEq(HANDS.left, 1e-4)).toBe(true)

		local low = BearerRules.putDown(pose, momentAt(MOMENTS.DropSeconds / 2, 0), GRIP)
		expect(low.Y).toBeCloseTo(-MOMENTS.DropStuds, 4)
		expect(leanOf(pose)).toBeGreaterThan(25)

		BearerRules.putDown(pose, momentAt(MOMENTS.DropSeconds, 0), GRIP)
		expect(math.abs(leanOf(pose))).toBeLessThan(1)
	end)

	it("starts from where a heavy one is held", function()
		local held, sway = carrying({ load = 1 })
		local grip = { hands = handsOf(held), sway = sway }

		local first = BearerRules.putDown(PoseRules.straight(), momentAt(0, 0), grip)

		expect(first:FuzzyEq(sway, 1e-4)).toBe(true)
	end)
end)

describe("BearerRules.fright", function()
	it("throws both arms up and the back away, and it passes", function()
		local pose = PoseRules.straight()

		BearerRules.fright(pose, momentAt(0.05, 0))
		local hand = pose.turns.LeftShoulder * Vector3.new(0, -1, 0)
		expect(hand.Y).toBeGreaterThan(0.5)
		expect(leanOf(pose)).toBeLessThan(-10)
		expect(pose.hands).toBeNil()

		BearerRules.fright(pose, momentAt(MOMENTS.FrightSeconds, 0))
		expect(math.abs(leanOf(pose))).toBeLessThan(1)
	end)
end)
