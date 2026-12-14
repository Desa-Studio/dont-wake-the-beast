--!strict
-- Tests for the pose of a creature at an instant of a clip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView
local CreaturePose = require(BeastView.CreaturePose)

local HEAD_PIVOT = Vector3.new(0, 1, -1)

-- Whether two CFrames are the same place and the same turn, give or take rounding.
local function same(a: CFrame, b: CFrame): boolean
	return a.Position:FuzzyEq(b.Position, 1e-4)
		and a.LookVector:FuzzyEq(b.LookVector, 1e-4)
		and a.UpVector:FuzzyEq(b.UpVector, 1e-4)
end

local function about(pivot: Vector3, turn: CFrame): CFrame
	return CFrame.new(pivot) * turn * CFrame.new(-pivot)
end

describe("CreaturePose.sample", function()
	it("leaves a bone without a track where it is at rest", function()
		local pose = CreaturePose.sample(FakeCreature, "Idle", 0.4)
		expect(same(pose.Body, CFrame.identity)).toBe(true)
		expect(same(pose.Eyes, CFrame.identity)).toBe(true)
	end)

	it("turns a bone about its pivot, half the turn half way between two keys", function()
		local pose = CreaturePose.sample(FakeCreature, "Sleep", 0.5)
		expect(same(pose.Head, about(HEAD_PIVOT, CFrame.Angles(math.rad(45), 0, 0)))).toBe(true)
		expect(pose.Head:PointToWorldSpace(HEAD_PIVOT):FuzzyEq(HEAD_PIVOT, 1e-4)).toBe(true)
	end)

	it("wraps a looping clip past its end", function()
		local late = CreaturePose.sample(FakeCreature, "Sleep", 2.5)
		expect(same(late.Head, CreaturePose.sample(FakeCreature, "Sleep", 0.5).Head)).toBe(true)
	end)

	it("holds the last key of a clip that plays once", function()
		local held = CreaturePose.sample(FakeCreature, "Awake", 5)
		expect(same(held.Head, about(HEAD_PIVOT, CFrame.Angles(0, math.rad(90), 0)))).toBe(true)
	end)

	it("carries a child bone with its parent", function()
		local pose = CreaturePose.sample(FakeCreature, "Run", 1)
		expect(same(pose.Body, CFrame.new(0, 1, 0))).toBe(true)
		expect(same(pose.Head, CFrame.new(0, 1, 0))).toBe(true)
		expect(same(pose.Eyes, CFrame.new(0, 1, 0))).toBe(true)
	end)

	it("gives the rest pose for a clip the creature does not have", function()
		expect(same(CreaturePose.sample(FakeCreature, "Fly", 1).Head, CFrame.identity)).toBe(true)
	end)
end)

describe("CreaturePose.blend", function()
	it("is the first pose at 0, the second at 1 and between them in between", function()
		local from = CreaturePose.sample(FakeCreature, "Run", 0)
		local to = CreaturePose.sample(FakeCreature, "Run", 1)
		expect(same(CreaturePose.blend(from, to, 0).Body, from.Body)).toBe(true)
		expect(same(CreaturePose.blend(from, to, 1).Body, to.Body)).toBe(true)
		expect(same(CreaturePose.blend(from, to, 0.5).Body, CFrame.new(0, 0.5, 0))).toBe(true)
	end)
end)

describe("CreaturePose.clipFor", function()
	it("sleeps while it sleeps, runs loose and awake, and idles in the pen", function()
		expect(CreaturePose.clipFor("Sleeping", false)).toBe("Sleep")
		expect(CreaturePose.clipFor("Loose", false)).toBe("Sleep")
		expect(CreaturePose.clipFor("Loose", true)).toBe("Run")
		expect(CreaturePose.clipFor("Penned", true)).toBe("Idle")
		expect(CreaturePose.clipFor(nil, false)).toBe("Sleep")
	end)
end)

describe("CreaturePose.bubble", function()
	it("reads the snore bubble between its keys", function()
		expect(CreaturePose.bubble(FakeCreature, "Sleep", 0.5)).toBeCloseTo(0.15, 4)
		expect(CreaturePose.bubble(FakeCreature, "Sleep", 2)).toBeCloseTo(0, 4)
	end)

	it("is nothing in a clip without one", function()
		expect(CreaturePose.bubble(FakeCreature, "Idle", 0.5)).toBe(0)
	end)
end)
