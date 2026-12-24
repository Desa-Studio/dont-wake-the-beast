--!strict
-- Tests for UnrestRules: a beast in somebody's arms shows the same as its bar, one step after another.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)
local UnrestRules = require(ReplicatedStorage.Shared.Rules.UnrestRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local UNREST = Tantrums.Unrest

-- The most that `of` gives over ten seconds.
local function mostOf(of: (seconds: number) -> number): number
	local most = 0
	for step = 0, 1000 do
		most = math.max(most, math.abs(of(step / 100)))
	end
	return most
end

-- How far a gesture is from rest: degrees and studs together.
local function sizeOf(at: CFrame): number
	local _, angle = at:ToAxisAngle()
	return math.deg(math.abs(angle)) + at.Position.Magnitude * 10
end

describe("UnrestRules.stageOf", function()
	it("steps up at 50, 25 and 10", function()
		expect(UnrestRules.stageOf(51)).toBe("Calm")
		expect(UnrestRules.stageOf(50)).toBe("Ear")
		expect(UnrestRules.stageOf(25)).toBe("Eye")
		expect(UnrestRules.stageOf(10)).toBe("Struggle")
		expect(UnrestRules.stageOf(0)).toBe("Struggle")
	end)

	it("reads the mood of the beast of somebody else, whose bar nobody else has", function()
		expect(UnrestRules.stageOfMood("Asleep")).toBe("Calm")
		expect(UnrestRules.stageOfMood("Restless")).toBe("Eye")
		expect(UnrestRules.stageOfMood("Awake")).toBe("Struggle")
		expect(UnrestRules.stageOfMood(nil)).toBe("Calm")
	end)
end)

describe("UnrestRules.gesture", function()
	it("moves more at each step, and not at all while it is calm", function()
		local sizes = {}
		for index, stage in { "Calm", "Ear", "Eye", "Struggle" } :: { UnrestRules.Stage } do
			sizes[index] = mostOf(function(seconds: number)
				return sizeOf(UnrestRules.gesture(stage, seconds, 1))
			end)
		end
		expect(sizes[1]).toBe(0)
		expect(sizes[2]).toBeGreaterThan(0)
		expect(sizes[3]).toBeGreaterThan(sizes[2])
		expect(sizes[4]).toBeGreaterThan(sizes[3])
	end)

	it("rests between two growls", function()
		local at = UnrestRules.gesture("Eye", UNREST.GrowlEvery - 0.1, 1)
		expect(at:FuzzyEq(CFrame.identity, 1e-4)).toBe(true)
	end)
end)

describe("UnrestRules.ear", function()
	it("flicks now and then, only once it is under 50", function()
		expect(UnrestRules.ear("Calm", 0.1)).toBe(0)
		local most = mostOf(function(seconds: number)
			return UnrestRules.ear("Ear", seconds)
		end)
		expect(most).toBeGreaterThan(20)
		expect(UnrestRules.ear("Ear", UNREST.EarEvery - 0.1)).toBe(0)
	end)
end)

describe("UnrestRules.eye", function()
	it("is shut over 25, half open under it and wide open while it struggles", function()
		expect(UnrestRules.eye("Ear", 1)).toBe(0)
		expect(UnrestRules.eye("Eye", 1)).toBeCloseTo(0.5, 1)
		expect(UnrestRules.eye("Struggle", 1)).toBe(1)
	end)

	it("opens over a moment and not at once", function()
		expect(UnrestRules.eye("Struggle", 0)).toBe(0)
	end)
end)

describe("UnrestRules.towards", function()
	it("turns to where it heard somebody, as far as its neck goes", function()
		local at = CFrame.new(0, 0, 0)
		-- Ahead is -Z; a positive turn goes to its left, -X.
		expect(UnrestRules.towards(at, Vector3.new(0, 5, -10), 40)).toBeCloseTo(0, 3)
		expect(UnrestRules.towards(at, Vector3.new(-3, 0, -10), 40)).toBeGreaterThan(10)
		expect(UnrestRules.towards(at, Vector3.new(10, 0, 1), 40)).toBe(-40)
	end)
end)
