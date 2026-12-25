--!strict
-- Tests for the pose of a creature at an instant of a clip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView
local CreaturePose = require(BeastView.CreaturePose)

local HEAD_PIVOT = Vector3.new(0, 1, -1)
local ASLEEP = assert(FakeSleeper.Asleep, "expected a sleeping body")
-- Four seconds: 1.6 breathing in and 2.4 breathing out, with a bubble of 0.3.
local BREATH = ASLEEP.Breaths.Sleep

-- Whether two CFrames are the same place and the same turn, give or take rounding.
local function same(a: CFrame, b: CFrame): boolean
	return a.Position:FuzzyEq(b.Position, 1e-4)
		and a.LookVector:FuzzyEq(b.LookVector, 1e-4)
		and a.UpVector:FuzzyEq(b.UpVector, 1e-4)
end

local function about(pivot: Vector3, turn: CFrame): CFrame
	return CFrame.new(pivot) * turn * CFrame.new(-pivot)
end

-- What `problem` says of the sleeper once its breath `name` is `breath`, or is gone.
local function problemWith(name: string, breath: Creature.Breath?): string?
	-- Reason: the fake is read-only by type; a copy with another breath is built loosely.
	local broken: any, asleep: any = table.clone(FakeSleeper), table.clone(ASLEEP)
	local breaths: any = table.clone(ASLEEP.Breaths)
	breaths[name] = breath
	asleep.Breaths = breaths
	broken.Asleep = asleep
	return CreaturePose.problem(broken)
end

local function breathOf(seconds: number, inhale: number): Creature.Breath
	return { Seconds = seconds, Inhale = inhale, Taller = 0.025, Wider = 0.015, Bubble = 0 }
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

describe("CreaturePose.at", function()
	it("is the pose of the clip at the nearest sixtieth of a second", function()
		for _, seconds in { 0, 0.21, 0.5, 1.999, 2.7 } do
			local step = math.round(seconds * 60) / 60
			local pose = CreaturePose.at(FakeCreature, "Sleep", seconds)
			for bone, place in CreaturePose.sample(FakeCreature, "Sleep", step) do
				expect(same(pose[bone], place)).toBe(true)
			end
		end
	end)

	it("works out each one once, for every turn of a clip that loops", function()
		local pose = CreaturePose.at(FakeCreature, "Sleep", 0.5)
		expect(CreaturePose.at(FakeCreature, "Sleep", 2.5)).toBe(pose)
		expect(CreaturePose.at(FakeCreature, "Sleep", 0.505)).toBe(pose)
		expect(CreaturePose.at(FakeCreature, "Sleep", 0.6)).never.toBe(pose)
		expect(CreaturePose.at(FakeCreature, "Run", 0.5)).never.toBe(pose)
	end)

	-- They are kept for the whole session: a copy of what the parent already has is memory for nothing.
	it("keeps no place of its own for a bone that only follows its parent", function()
		local pose = CreaturePose.at(FakeCreature, "Run", 0.7)
		expect(rawequal(pose.Head, pose.Body)).toBe(true)
		expect(rawequal(pose.Eyes, pose.Body)).toBe(true)
		expect(same(pose.Eyes, CFrame.new(0, 0.7, 0))).toBe(true)
	end)

	it("shares them with the variants of the creature, which move with its clips", function()
		-- Reason: the fake is read-only by type; its variant is built loosely.
		local variant: any = table.clone(FakeCreature)
		variant.Pieces = {}
		expect(CreaturePose.at(variant, "Run", 0.5)).toBe(CreaturePose.at(FakeCreature, "Run", 0.5))
	end)

	it("holds the end of a clip that plays once, and rests in one it does not have", function()
		expect(CreaturePose.at(FakeCreature, "Awake", 9)).toBe(
			CreaturePose.at(FakeCreature, "Awake", 1)
		)
		expect(same(CreaturePose.at(FakeCreature, "Fly", 1).Head, CFrame.identity)).toBe(true)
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

describe("CreaturePose.lying", function()
	it("draws the sleeping body for Sleep and Stir, and for no other clip", function()
		expect(CreaturePose.lying(FakeSleeper, "Sleep")).toBe(ASLEEP)
		expect(CreaturePose.lying(FakeSleeper, "Stir")).toBe(ASLEEP)
		for _, clipName in { "Awake", "Idle", "Walk", "Run", "Fly" } do
			expect(CreaturePose.lying(FakeSleeper, clipName)).toBeNil()
		end
	end)

	it("draws no sleeping body for a creature that has none", function()
		expect(CreaturePose.lying(FakeCreature, "Sleep")).toBeNil()
	end)
end)

-- The figures are those of `swell` and `snore` in creatures/gen/clips.py.
describe("CreaturePose.swell", function()
	it("swells to one at the end of the breath in and back to nothing", function()
		expect(CreaturePose.swell(BREATH, 0)).toBeCloseTo(0, 6)
		expect(CreaturePose.swell(BREATH, 0.4)).toBeCloseTo(0.146447, 6)
		expect(CreaturePose.swell(BREATH, 0.8)).toBeCloseTo(0.5, 6)
		expect(CreaturePose.swell(BREATH, 1.6)).toBeCloseTo(1, 6)
		expect(CreaturePose.swell(BREATH, 2.8)).toBeCloseTo(0.5, 6)
		expect(CreaturePose.swell(BREATH, 3.4)).toBeCloseTo(0.146447, 6)
		expect(CreaturePose.swell(BREATH, 4)).toBeCloseTo(0, 6)
	end)

	it("wraps a breath past its end", function()
		expect(CreaturePose.swell(BREATH, 5.6)).toBeCloseTo(1, 6)
		expect(CreaturePose.swell(BREATH, 8.4)).toBeCloseTo(0.146447, 6)
		expect(CreaturePose.snore(BREATH, 6.5)).toBeCloseTo(0.15, 6)
	end)
end)

describe("CreaturePose.growth", function()
	it("grows a body more in height than in width, and back to its size at rest", function()
		expect(CreaturePose.growth(BREATH, 0):FuzzyEq(Vector3.one, 1e-6)).toBe(true)
		local top = Vector3.new(1.015, 1.025, 1.015)
		expect(CreaturePose.growth(BREATH, 1.6):FuzzyEq(top, 1e-6)).toBe(true)
	end)
end)

describe("CreaturePose.grown", function()
	it("moves a point away from the ground under the middle of the body", function()
		-- The body is off the creature's origin: it grows about (1, 0, -2).
		local lying = table.clone(ASLEEP) :: any
		lying.Offset = Vector3.new(1, 0.5, -2)
		local growth = Vector3.new(2, 3, 2)
		local function at(x: number, y: number, z: number): Vector3
			return CreaturePose.grown(lying, Vector3.new(x, y, z), growth)
		end
		expect(at(1, 0, -2)).toEqual(Vector3.new(1, 0, -2))
		expect(at(1, 0.5, -2)).toEqual(Vector3.new(1, 1.5, -2))
		expect(at(2, 1, -4)).toEqual(Vector3.new(3, 3, -6))
	end)
end)

describe("CreaturePose.snore", function()
	it("grows the bubble while it breathes out and bursts it", function()
		expect(CreaturePose.snore(BREATH, 0.8)).toBe(0)
		expect(CreaturePose.snore(BREATH, 1.6)).toBe(0)
		expect(CreaturePose.snore(BREATH, 2.5)).toBeCloseTo(0.15, 6)
		-- It bursts at 3.4 seconds, three quarters into the breath out.
		expect(CreaturePose.snore(BREATH, 3.39)).toBeCloseTo(0.298333, 6)
		expect(CreaturePose.snore(BREATH, 3.41)).toBe(0)
		expect(CreaturePose.snore(ASLEEP.Breaths.Stir, 1)).toBe(0)
	end)
end)

describe("CreaturePose.problem", function()
	it("finds nothing wrong with a creature with or without a sleeping body", function()
		expect(CreaturePose.problem(FakeCreature)).toBeNil()
		expect(CreaturePose.problem(FakeSleeper)).toBeNil()
	end)

	it("finds nothing wrong with any creature of the game", function()
		for id, creature in Creatures do
			expect({ id, CreaturePose.problem(creature) or "fine" }).toEqual({ id, "fine" })
		end
	end)

	it("names a piece without a bone", function()
		-- Reason: the fake is read-only by type; a copy with another piece is built loosely.
		local broken: any = table.clone(FakeCreature)
		local wing: any = table.clone(FakeCreature.Pieces[1])
		wing.Name = "Wing"
		broken.Pieces = { FakeCreature.Pieces[2], wing }
		local problem = assert(CreaturePose.problem(broken), "expected a problem")
		expect((string.find(problem, "Wing", 1, true))).never.toBeNil()
	end)

	it("names a sleeping body without the breath of Sleep or of Stir", function()
		for _, name in { "Sleep", "Stir" } do
			local problem = assert(problemWith(name, nil), "expected a problem")
			expect((string.find(problem, name, 1, true))).never.toBeNil()
		end
	end)

	it("names a breath that is not longer than its breath in", function()
		for _, breath in { breathOf(1.6, 1.6), breathOf(1, 1.6), breathOf(0, 0), breathOf(0, -1) } do
			local problem = assert(problemWith("Stir", breath), "expected a problem")
			expect((string.find(problem, "Stir", 1, true))).never.toBeNil()
		end
	end)
end)
