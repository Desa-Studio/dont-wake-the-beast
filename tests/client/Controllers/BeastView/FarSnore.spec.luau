--!strict
-- Tests for the snore bubble of a creature that sleeps too far to be animated: it says from afar that the
-- creature sleeps, only while it does, and is written a few times in each breath.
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

local FAR = CreatureView.FarBubble
local HERE = Vector3.new(0, 500, 0)
local FRAME = 1 / 60
local FRAMES = math.ceil(FAR.Seconds / FRAME)
local ASLEEP = assert(FakeSleeper.Asleep, "expected a sleeping body")
-- A sleeper whose far mesh is taller than the body it sleeps in, as one with spikes on its back.
local TALL = 3
local function spiky(): Creature.Creature
	-- Reason: the fake is read-only by type; a copy with another mesh is built loosely.
	local copy: any = table.clone(FakeSleeper)
	copy.FarSleepOffset, copy.FarSleepSize = Vector3.new(0, TALL / 2, 0), Vector3.new(2, TALL, 3)
	return table.freeze(copy)
end
-- How high that mesh reaches: the body is 2 studs tall, so its ground is 1 under the middle.
local BACK = HERE.Y - 1 + TALL

-- Required again in every test, after the modules are reset, so that each starts without drawings.
local CreatureDrawings = require(BeastView.CreatureDrawings)
local root: Folder

local function drawn(studs: number, clip: string?, size: string?): Model
	local spec = { name = "beast", species = "sleeper", clip = clip or "Sleep", size = size }
	local drawing = assert(CreatureDrawings.build(spec), "expected a drawing")
	drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -studs)))
	drawing.Parent = root
	return drawing
end

local function bubbleOf(drawing: Model): BasePart
	return drawing:FindFirstChild("Bubble") :: BasePart
end

-- What the bubble of `drawing` does in a whole breath: the sizes it shows, in order, its lowest and its
-- highest places and how many frames it is hidden in.
local function breath(
	drawing: Model
): { sizes: { number }, low: number, top: number, hidden: number }
	local seen = { sizes = {}, low = math.huge, top = -math.huge, hidden = 0 }
	local bubble = bubbleOf(drawing)
	for _ = 1, FRAMES do
		CreatureDrawings.step(FRAME, HERE)
		if bubble.Transparency == 1 then
			seen.hidden += 1
		else
			seen.low = math.min(seen.low, bubble.Position.Y)
			seen.top = math.max(seen.top, bubble.Position.Y)
			if seen.sizes[#seen.sizes] ~= bubble.Size.X then
				table.insert(seen.sizes, bubble.Size.X)
			end
		end
	end
	return seen
end

beforeEach(function()
	jest.resetModules()
	root = Instance.new("Folder")
	root.Parent = Workspace
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = { sleeper = spiky(), plain = FakeCreature },
		createMeshPart = function(): BasePart
			return Instance.new("Part")
		end,
	})
	CreatureDrawings.load(function() end)
	task.wait()
end)

afterEach(function()
	root:Destroy()
end)

describe("The snore of a far creature", function()
	it("grows, floats up over its back and bursts, a few sizes in each breath", function()
		local drawing = drawn(80)
		local seen = breath(drawing)
		expect(#seen.sizes >= FAR.Steps - 1 and #seen.sizes <= FAR.Steps + 1).toBe(true)
		expect(math.max(table.unpack(seen.sizes))).toBeCloseTo(
			2 * math.min(80 * FAR.Share, FAR.Most),
			1
		)
		-- Whoever comes from behind would not see it on its snout.
		expect(seen.low > BACK).toBe(true)
		expect(seen.top > BACK + FAR.Rise).toBe(true)
		local quiet = (FAR.Seconds - FAR.Grows) / FRAME
		expect(math.abs(seen.hidden - quiet) <= 2).toBe(true)
	end)

	it("looks as big at any distance, up to the most it gets", function()
		-- In Low they are far from nearer on.
		require(BeastView.CreatureLevels).setDetail("Low")
		local near = math.max(table.unpack(breath(drawn(40)).sizes))
		local farther = math.max(table.unpack(breath(drawn(50)).sizes))
		expect(farther / near).toBeCloseTo(50 / 40, 1)
		local farthest = math.max(table.unpack(breath(drawn(FAR.Studs - 1)).sizes))
		expect(farthest).toBeCloseTo(2 * math.min((FAR.Studs - 1) * FAR.Share, FAR.Most), 1)
	end)

	it("goes by the size of the creature: hardly any for one that sprouts", function()
		local drawing = drawn(80)
		drawing:ScaleTo(0.1)
		expect(math.max(table.unpack(breath(drawing).sizes)) < 0.5).toBe(true)
		drawing:ScaleTo(2.5)
		-- The one it showed was made as many times bigger with it.
		breath(drawing)
		expect(math.max(table.unpack(breath(drawing).sizes))).toBeCloseTo(2 * FAR.Most, 1)
	end)

	it("does not go with those of the others: each has its own moment", function()
		local one, other = drawn(80), drawn(80)
		local together = 0
		for _ = 1, FRAMES do
			CreatureDrawings.step(FRAME, HERE)
			together += if bubbleOf(one).Size == bubbleOf(other).Size then 1 else 0
		end
		expect(together < FRAMES / 2).toBe(true)
	end)
end)

describe("How a far snore looks", function()
	it("is less clear and bluer than a near one, which it is again as it comes near", function()
		local drawing = drawn(80)
		local bubble = bubbleOf(drawing)
		CreatureDrawings.step(FRAME, HERE)
		expect(bubble.Transparency).toBeCloseTo(FAR.Through, 5)
		expect(bubble.Color).toEqual(FAR.Color)
		expect(FAR.Through < CreatureView.BubbleThrough).toBe(true)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -10)))
		CreatureDrawings.step(ASLEEP.Breaths.Sleep.Seconds * 0.7, HERE)
		expect(bubble.Transparency).toBeCloseTo(CreatureView.BubbleThrough, 5)
		expect(bubble.Color).toEqual(CreatureView.BubbleColor)
	end)
end)

describe("What a far snore costs", function()
	it("is written a few times in a breath, though its creature moves in every frame", function()
		local drawing = drawn(80)
		CreatureDrawings.step(FRAME, HERE)
		local bubble, pivot = bubbleOf(drawing), assert(drawing.PrimaryPart, "no root")
		local written, last = 0, bubble.Position
		for _ = 1, FRAMES do
			-- Its root alone, as Carry does: what hangs from it is not taken along.
			pivot.CFrame += Vector3.new(0.05, 0, 0)
			CreatureDrawings.step(FRAME, HERE)
			if bubble.Position ~= last then
				written, last = written + 1, bubble.Position
			end
		end
		expect(written > 0 and written <= FAR.Steps + 1).toBe(true)
	end)
end)

describe("No snore from afar", function()
	it("for one that is awake, nor for one that has just woken", function()
		expect(#breath(drawn(80, "Idle")).sizes).toBe(0)
		local drawing = drawn(80)
		expect(#breath(drawing).sizes > 0).toBe(true)
		CreatureDrawings.play(drawing, "Run")
		expect(#breath(drawing).sizes).toBe(0)
	end)

	it("for one that sleeps badly, whose breath has no bubble", function()
		expect(#breath(drawn(80, "Stir")).sizes).toBe(0)
	end)

	it("for one so far that nobody would see it", function()
		local drawing = drawn(80)
		breath(drawing)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -FAR.Studs - 1)))
		breath(drawing)
		expect(#breath(drawing).sizes).toBe(0)
	end)
end)

describe("A snore that comes near", function()
	it("is that of its breath again, no bigger than those of the near ones", function()
		local drawing = drawn(80)
		breath(drawing)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -10)))
		local most = ASLEEP.Breaths.Sleep.Bubble
		expect(math.max(table.unpack(breath(drawing).sizes)) <= 2 * most + 0.01).toBe(true)
	end)
end)
