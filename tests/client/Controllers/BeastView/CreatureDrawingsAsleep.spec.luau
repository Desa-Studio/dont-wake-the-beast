--!strict
-- Tests for the drawings of the creatures that sleep in a body of their own: when that body is
-- shown, how it breathes, how it gives way to the pieces and back, and that the creatures without
-- one are drawn as before beside them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView

local CreaturePose = require(BeastView.CreaturePose)

local HERE = Vector3.new(0, 500, 0)
local FRAME = 1 / 60
local ASLEEP = assert(FakeSleeper.Asleep, "expected a sleeping body")
local INHALE = ASLEEP.Breaths.Sleep.Inhale
-- How much a sleeping body grows by the top of its breath.
local GROWN = Vector3.new(1.015, 1.025, 1.015)
local BODY, PIECES = { "SleepBody", "SleepGlow" }, { "Body", "Head", "Eyes" }

-- FakeSleeper without the clip that wakes it.
local function withoutAwake(): Creature.Creature
	local clips = table.clone(FakeSleeper.Clips)
	clips.Awake = nil
	-- Reason: the fake is read-only by type; a copy with other clips is built loosely.
	local copy: any = table.clone(FakeSleeper)
	copy.Clips = table.freeze(clips)
	return table.freeze(copy)
end
local SUDDEN_SLEEPER = withoutAwake()

-- Required again in every test, after the modules are reset, so that each starts without drawings.
local CreatureDrawings = require(BeastView.CreatureDrawings)
local root: Folder

-- Loads three species: `sleeper` has a sleeping body, `sudden` has one and no clip to wake with,
-- and `plain` has none.
local function boot(maxAnimated: number?)
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = { sleeper = FakeSleeper, sudden = SUDDEN_SLEEPER, plain = FakeCreature },
		createMeshPart = function(meshId: string): BasePart
			local made = Instance.new("Part")
			made.Name = meshId
			return made
		end,
		maxAnimated = maxAnimated,
	})
	CreatureDrawings.load(function() end)
	task.wait()
end

-- A drawing of `species` whose body is `studs` in front of HERE.
local function drawn(studs: number, species: string): Model
	local drawing = assert(
		CreatureDrawings.build({ name = "beast", species = species, clip = "Sleep" }),
		"expected a drawing"
	)
	drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -studs)))
	drawing.Parent = root
	return drawing
end

local function part(drawing: Model, name: string): BasePart
	return drawing:FindFirstChild(name) :: BasePart
end

local function shown(drawing: Model, name: string): boolean
	return part(drawing, name).Transparency < 1
end

-- Expects `drawing` to show every part of `names`, or none of them.
local function expectShown(drawing: Model, names: { string }, wanted: boolean)
	for _, name in names do
		expect({ name, shown(drawing, name) }).toEqual({ name, wanted })
	end
end

-- Where `point`, from the creature's origin, is for a creature drawn 10 studs in front of HERE: its
-- body is 2 studs tall, so its ground is 1 under the middle.
local function inWorld(point: Vector3): Vector3
	return HERE + Vector3.new(0, -1, -10) + point
end

-- Expects every piece of `drawing`, 10 studs in front of HERE, where `clip` has it `seconds` in.
local function expectPose(drawing: Model, clip: string, seconds: number)
	local pose = CreaturePose.sample(FakeSleeper, clip, seconds)
	local pivots = {}
	for _, bone in FakeSleeper.Bones do
		pivots[bone.Name] = bone.Pivot
	end
	for _, piece in FakeSleeper.Pieces do
		local rest = CFrame.new(pivots[piece.Name] + piece.Offset)
		local wanted = CFrame.new(inWorld(Vector3.zero)) * pose[piece.Name] * rest
		local off = wanted:ToObjectSpace(part(drawing, piece.Name).CFrame)
		expect(off.Position.Magnitude).toBeCloseTo(0, 3)
		expect((off.LookVector + Vector3.zAxis).Magnitude).toBeCloseTo(0, 3)
	end
end

-- Has `drawing` run until its body is at the top of its hop, a stud up.
local function runToTheTop(drawing: Model)
	CreatureDrawings.play(drawing, "Run")
	-- All of Awake, and then a second of Run.
	CreatureDrawings.step(1.5, HERE)
	CreatureDrawings.step(1, HERE)
	expectPose(drawing, "Run", 1)
end

beforeEach(function()
	jest.resetModules()
	root = Instance.new("Folder")
	root.Parent = Workspace
end)

afterEach(function()
	root:Destroy()
end)

describe("CreatureDrawings asleep in a body of its own", function()
	it("shows the sleeping body of a near creature that sleeps, and none of its pieces", function()
		boot()
		local drawing = drawn(10, "sleeper")
		-- As it is built, and again once it has moved.
		for _ = 1, 2 do
			expectShown(drawing, { "SleepBody", "SleepGlow" }, true)
			expectShown(drawing, { "Body", "Head", "Eyes", "FarSleep", "FarStand" }, false)
			CreatureDrawings.step(FRAME, HERE)
		end
	end)

	it(
		"shows the far sleeping mesh of a far creature, and neither its body nor its pieces",
		function()
			boot()
			local drawing = drawn(200, "sleeper")
			CreatureDrawings.step(FRAME, HERE)
			expectShown(drawing, { "FarSleep" }, true)
			expectShown(drawing, { "SleepBody", "SleepGlow", "FarStand" }, false)
			expectShown(drawing, { "Body", "Head", "Eyes" }, false)
		end
	)

	it("shows its pieces and not its sleeping body once it wakes", function()
		boot()
		local drawing = drawn(10, "sleeper")
		CreatureDrawings.step(2.5, HERE)
		CreatureDrawings.play(drawing, "Run")
		CreatureDrawings.step(FRAME, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Awake")
		expectShown(drawing, { "Body", "Head", "Eyes" }, true)
		expectShown(drawing, { "SleepBody", "SleepGlow", "Bubble" }, false)
	end)
end)

describe("CreatureDrawings asleep and still", function()
	it(
		"builds a drawing that is not animated as its sleeping body alone, and leaves it still",
		function()
			boot()
			local still = assert(
				CreatureDrawings.build({ name = "carried", species = "sleeper" }),
				"expected a drawing"
			)
			still.Parent = root
			local names = {}
			for _, child in still:GetChildren() do
				table.insert(names, child.Name)
			end
			table.sort(names)
			expect(names).toEqual({ "Root", "SleepBody", "SleepGlow" })
			-- Beside one that moves, so that the steps have work to do.
			drawn(10, "sleeper")
			for _ = 1, 3 do
				CreatureDrawings.step(0.5, HERE)
			end
			expectShown(still, { "SleepBody", "SleepGlow" }, true)
			expect(part(still, "SleepBody").Size:FuzzyEq(ASLEEP.Size, 1e-4)).toBe(true)
		end
	)
end)

describe("CreatureDrawings breath", function()
	it(
		"breathes: at the top of the breath it is taller and wider, and still on the ground",
		function()
			boot()
			local body = part(drawn(10, "sleeper"), "SleepBody")
			expect(body.Size:FuzzyEq(ASLEEP.Size, 1e-4)).toBe(true)
			CreatureDrawings.step(INHALE, HERE)
			expect(body.Size:FuzzyEq(ASLEEP.Size * GROWN, 1e-4)).toBe(true)
			expect(body.Position.Y - body.Size.Y / 2).toBeCloseTo(inWorld(Vector3.zero).Y, 3)
		end
	)

	it("keeps what glows where it grows from as the body breathes", function()
		boot()
		local glow = part(drawn(10, "sleeper"), "SleepGlow")
		CreatureDrawings.step(INHALE, HERE)
		expect(glow.Size:FuzzyEq(ASLEEP.GlowSize * GROWN, 1e-4)).toBe(true)
		-- The middle of the body is over the origin, so its glow moves away from there.
		expect((glow.Position - inWorld(ASLEEP.GlowOffset * GROWN)).Magnitude).toBeCloseTo(0, 3)
	end)

	it("does not breathe beyond the nearest it may animate", function()
		boot(0)
		local body = part(drawn(10, "sleeper"), "SleepBody")
		CreatureDrawings.step(INHALE, HERE)
		expect(body.Size:FuzzyEq(ASLEEP.Size, 1e-4)).toBe(true)
		expect((body.Position - inWorld(ASLEEP.Offset)).Magnitude).toBeCloseTo(0, 3)
	end)
end)

describe("CreatureDrawings snore and neighbours", function()
	it("blows the snore bubble at the sleeping snout while it breathes out", function()
		boot()
		local bubble = part(drawn(10, "sleeper"), "Bubble")
		CreatureDrawings.step(0.8, HERE)
		expect(bubble.Transparency).toBe(1)
		-- 2.5 seconds in, the bubble is half grown and the body 0.691342 of the way up.
		CreatureDrawings.step(1.7, HERE)
		expect(bubble.Transparency).toBe(CreatureView.BubbleThrough)
		expect(bubble.Size.X).toBeCloseTo(0.3, 3)
		local snout = ASLEEP.Snout * (Vector3.one + (GROWN - Vector3.one) * 0.691342)
		local over = Vector3.new(0, CreatureView.BubbleLift * 0.15, 0)
		expect((bubble.Position - inWorld(snout + over)).Magnitude).toBeCloseTo(0, 3)
	end)

	it("draws a creature without a sleeping body as before, beside one that has it", function()
		boot()
		local plain, sleeper = drawn(10, "plain"), drawn(10, "sleeper")
		local head = part(plain, "Head").CFrame
		CreatureDrawings.step(0.5, HERE)
		expect(plain:FindFirstChild("SleepBody")).toBeNil()
		expectShown(plain, { "Body", "Head" }, true)
		expect(part(plain, "Head").CFrame.LookVector:FuzzyEq(head.LookVector, 1e-3)).toBe(false)
		expectShown(sleeper, { "SleepBody" }, true)
		expect(part(sleeper, "SleepBody").Size.Y).toBeGreaterThan(ASLEEP.Size.Y)
	end)
end)

describe("CreatureDrawings waking from a body of its own", function()
	it("swaps the body for the pieces on the first frame of Awake, without a blend", function()
		boot()
		local drawing = drawn(10, "sleeper")
		-- It has run before, so that its pieces come from a pose that is not that of Awake.
		runToTheTop(drawing)
		CreatureDrawings.play(drawing, "Sleep")
		CreatureDrawings.step(1, HERE)
		CreatureDrawings.play(drawing, "Run")
		CreatureDrawings.step(FRAME, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Awake")
		expectShown(drawing, BODY, false)
		expectShown(drawing, PIECES, true)
		expectPose(drawing, "Awake", FRAME)
	end)

	it("never shows the body and the pieces together, nor neither of them", function()
		boot()
		local drawing = drawn(10, "sleeper")
		local function watch(clip: string, frames: number, lies: boolean)
			CreatureDrawings.play(drawing, clip)
			for _ = 1, frames do
				CreatureDrawings.step(FRAME, HERE)
				expectShown(drawing, BODY, lies)
				expectShown(drawing, PIECES, not lies)
			end
		end
		watch("Sleep", 5, true)
		-- Long enough to go through Awake and into Run.
		watch("Run", 80, false)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Run")
		watch("Sleep", 20, true)
	end)
end)

describe("CreatureDrawings waking without playing Awake", function()
	it("wakes a creature without an Awake clip straight into its pieces", function()
		boot()
		local drawing = drawn(10, "sudden")
		CreatureDrawings.step(FRAME, HERE)
		CreatureDrawings.play(drawing, "Run")
		CreatureDrawings.step(FRAME, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Run")
		expectShown(drawing, BODY, false)
		expectShown(drawing, PIECES, true)
		expectPose(drawing, "Run", FRAME)
	end)

	it("does not melt from a pose nobody saw when its clip changes twice in a frame", function()
		boot()
		local drawing = drawn(10, "sleeper")
		runToTheTop(drawing)
		CreatureDrawings.play(drawing, "Sleep")
		CreatureDrawings.step(1, HERE)
		CreatureDrawings.play(drawing, "Run")
		CreatureDrawings.play(drawing, "Idle")
		CreatureDrawings.step(FRAME, HERE)
		expectPose(drawing, "Idle", FRAME)
	end)
end)

describe("CreatureDrawings between its body, its pieces and its far meshes", function()
	it("goes back to its sleeping body at once when it sleeps again", function()
		boot()
		local drawing = drawn(10, "sleeper")
		CreatureDrawings.step(INHALE, HERE)
		runToTheTop(drawing)
		CreatureDrawings.play(drawing, "Sleep")
		CreatureDrawings.step(FRAME, HERE)
		expectShown(drawing, PIECES, false)
		expectShown(drawing, BODY, true)
		local body = part(drawing, "SleepBody")
		expect((body.Size - ASLEEP.Size).Magnitude).toBeCloseTo(0, 3)
		expect((body.Position - inWorld(ASLEEP.Offset)).Magnitude).toBeCloseTo(0, 3)
	end)

	it(
		"shows the standing far mesh of a far creature that wakes, and its pieces once it is near",
		function()
			boot()
			local drawing = drawn(200, "sleeper")
			CreatureDrawings.step(FRAME, HERE)
			CreatureDrawings.play(drawing, "Run")
			CreatureDrawings.step(FRAME, HERE)
			expectShown(drawing, { "FarStand" }, true)
			expectShown(drawing, { "FarSleep", "SleepBody", "SleepGlow" }, false)
			expectShown(drawing, PIECES, false)
			drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -10)))
			CreatureDrawings.step(FRAME, HERE)
			expectShown(drawing, PIECES, true)
			expectShown(drawing, { "FarStand", "FarSleep", "SleepBody", "SleepGlow" }, false)
			expectPose(drawing, "Awake", FRAME)
		end
	)

	it("hides the snore bubble of one that wakes beyond the nearest it may animate", function()
		boot(1)
		local drawing = drawn(10, "sleeper")
		CreatureDrawings.step(2.5, HERE)
		expectShown(drawing, { "Bubble" }, true)
		-- From now on the one that may move is another, nearer.
		drawn(5, "sleeper")
		CreatureDrawings.play(drawing, "Run")
		CreatureDrawings.step(FRAME, HERE)
		expectShown(drawing, PIECES, true)
		expectShown(drawing, { "Bubble", "SleepBody", "SleepGlow" }, false)
	end)
end)

describe("CreatureDrawings blend", function()
	it("still melts between two clips of the pieces", function()
		boot()
		local drawing = drawn(10, "sleeper")
		runToTheTop(drawing)
		CreatureDrawings.play(drawing, "Idle")
		-- The body comes down from its hop in the 0.2 seconds of the blend.
		for _, up in { 1, 0.5, 0 } do
			CreatureDrawings.step(CreatureView.BlendSeconds / 2, HERE)
			local ground = inWorld(Vector3.zero).Y
			expect(part(drawing, "Body").Position.Y - ground).toBeCloseTo(1 + up, 3)
		end
	end)

	it("still melts a creature without a sleeping body as it wakes", function()
		boot()
		local drawing = drawn(10, "plain")
		CreatureDrawings.step(1, HERE)
		CreatureDrawings.play(drawing, "Run")
		CreatureDrawings.step(FRAME, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Awake")
		-- Asleep it had nodded a quarter turn: it looks up, not ahead as Awake begins.
		expect(part(drawing, "Head").CFrame.LookVector.Y).toBeCloseTo(1, 3)
	end)
end)
