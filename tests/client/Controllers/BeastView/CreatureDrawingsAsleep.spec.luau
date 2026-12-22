--!strict
-- Tests for the drawings of the creatures that sleep in a body of their own: when that body is
-- shown, how it breathes, and that the creatures without one are drawn as before beside them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView

local HERE = Vector3.new(0, 500, 0)
local FRAME = 1 / 60
local ASLEEP = assert(FakeSleeper.Asleep, "expected a sleeping body")
local INHALE = ASLEEP.Breaths.Sleep.Inhale
-- How much a sleeping body grows by the top of its breath.
local GROWN = Vector3.new(1.015, 1.025, 1.015)

-- Required again in every test, after the modules are reset, so that each starts without drawings.
local CreatureDrawings = require(BeastView.CreatureDrawings)
local root: Folder

-- Loads two species: `sleeper` has a sleeping body and `plain` has none.
local function boot(maxAnimated: number?)
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = { sleeper = FakeSleeper, plain = FakeCreature },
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
	local drawing = assert(CreatureDrawings.build("beast", species, true), "expected a drawing")
	drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -studs)))
	drawing.Parent = root
	return drawing
end

local function part(drawing: Model, name: string): BasePart
	return drawing:FindFirstChild(name) :: BasePart
end

local function shown(drawing: Model, name: string): boolean
	return part(drawing, name).Transparency == 0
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
			local still =
				assert(CreatureDrawings.build("carried", "sleeper", false), "expected a drawing")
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
		expect(bubble.Transparency).toBe(0)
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
