--!strict
-- Tests for when a breathing body is written: only once its height has moved enough to matter, and
-- always when something else could leave it wrong.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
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
local FAR_AWAY = HERE + Vector3.new(0, 0, 500)
local FRAME = 1 / 60
local ASLEEP = assert(FakeSleeper.Asleep, "expected a sleeping body")
local BREATH = ASLEEP.Breaths.Sleep
-- Half way through the breath in, where the body grows fastest: 0.00098 studs in SHORT seconds.
local FASTEST = BREATH.Inhale / 2
local SHORT = 0.04
-- A size no breath gives: a part that still has it after a step was not written.
local UNTOUCHED = Vector3.new(7, 7, 7)

-- Required again in every test, after the modules are reset, so that each starts without drawings.
local CreatureDrawings = require(BeastView.CreatureDrawings)
local root: Folder
local drawing: Model
local body: BasePart
local glow: BasePart

-- Moves everything on by `seconds` seen from `camera`, and says whether the body was written. Its
-- glow is written with it or not at all.
local function writes(seconds: number, camera: Vector3?): boolean
	body.Size, glow.Size = UNTOUCHED, UNTOUCHED
	CreatureDrawings.step(seconds, camera or HERE)
	local written = body.Size ~= UNTOUCHED
	expect(glow.Size ~= UNTOUCHED).toBe(written)
	return written
end

-- Expects the body and its glow at the size of `seconds` into the breath.
local function expectBreath(seconds: number)
	local growth = CreaturePose.growth(BREATH, seconds)
	expect(body.Size:FuzzyEq(ASLEEP.Size * growth, 1e-6)).toBe(true)
	expect(glow.Size:FuzzyEq(ASLEEP.GlowSize * growth, 1e-6)).toBe(true)
end

beforeEach(function()
	jest.resetModules()
	root = Instance.new("Folder")
	root.Parent = Workspace
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = { sleeper = FakeSleeper },
		createMeshPart = function(): BasePart
			return Instance.new("Part")
		end,
	})
	CreatureDrawings.load(function() end)
	task.wait()
	drawing = assert(
		CreatureDrawings.build({ name = "beast", species = "sleeper", clip = "Sleep" }),
		"expected a drawing"
	)
	drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -10)))
	drawing.Parent = root
	body = drawing:FindFirstChild("SleepBody") :: BasePart
	glow = drawing:FindFirstChild("SleepGlow") :: BasePart
end)

afterEach(function()
	root:Destroy()
end)

describe("CreatureDrawings breath that cannot be seen", function()
	it("does not write a body that has moved less than the step since it was written", function()
		expect(writes(FASTEST)).toBe(true)
		expect(writes(SHORT)).toBe(false)
	end)

	it("writes it once what it moved over several frames adds up to the step", function()
		writes(FASTEST)
		expect({ writes(SHORT), writes(SHORT), writes(SHORT) }).toEqual({ false, false, true })
		expectBreath(FASTEST + 3 * SHORT)
		-- What it moves next counts from there.
		expect({ writes(SHORT), writes(SHORT), writes(SHORT) }).toEqual({ false, false, true })
	end)

	it("never shows a height further than the step from that of its breath", function()
		local furthest = 0
		for frame = 1, 2 * BREATH.Seconds / FRAME do
			CreatureDrawings.step(FRAME, HERE)
			local height = ASLEEP.Size.Y * CreaturePose.growth(BREATH, frame * FRAME).Y
			furthest = math.max(furthest, math.abs(body.Size.Y - height))
			expect(body.Position.Y - body.Size.Y / 2).toBeCloseTo(HERE.Y - 1, 3)
		end
		expect(furthest).toBeGreaterThan(0)
		expect(furthest).toBeLessThan(CreatureView.BreathStep + 1e-6)
	end)

	it("ends at its rest size when its breath does, however little is left", function()
		-- An eighth of a second before the end it is 0.00017 studs over its rest height.
		writes(BREATH.Seconds - 0.125)
		CreatureDrawings.step(0.125, HERE)
		expect(body.Size).toBe(ASLEEP.Size)
		expect(glow.Size).toBe(ASLEEP.GlowSize)
	end)

	it("keeps blowing the snore bubble while the body is not written", function()
		CreatureDrawings.step(2.5, HERE)
		local bubble = drawing:FindFirstChild("Bubble") :: BasePart
		local before = bubble.Size.X
		expect(writes(SHORT)).toBe(false)
		expect(bubble.Size.X).toBeCloseTo(2 * CreaturePose.snore(BREATH, 2.5 + SHORT), 5)
		-- Nor is the bubble for what cannot be seen.
		local shown = bubble.Size.X
		CreatureDrawings.step(SHORT / 4, HERE)
		expect(bubble.Size.X).toBe(shown)
		expect(bubble.Size.X).toBeGreaterThan(before)
	end)
end)

describe("CreatureDrawings snore bubble of a big one", function()
	-- The end of the breath out, when the bubble is about to burst, and half of the way there.
	local FULL = BREATH.Inhale + 0.75 * (BREATH.Seconds - BREATH.Inhale) - 0.01
	local HALF = (BREATH.Inhale + FULL) / 2

	local function radiusAt(seconds: number): number
		CreatureDrawings.step(seconds, HERE)
		return (drawing:FindFirstChild("Bubble") :: BasePart).Size.X / 2
	end

	it("is as big for its size as that of any other, up to the most one takes", function()
		drawing:ScaleTo(2)
		expect(radiusAt(FULL)).toBeCloseTo(2 * BREATH.Bubble, 1)
	end)

	it("ends at the most one takes, and grows all the way to it", function()
		drawing:ScaleTo(10)
		expect(10 * BREATH.Bubble).toBeGreaterThan(CreatureView.BubbleMost)
		expect(radiusAt(HALF)).toBeCloseTo(CreatureView.BubbleMost / 2, 1)
		expect(radiusAt(FULL - HALF)).toBeCloseTo(CreatureView.BubbleMost, 1)
	end)
end)

describe("CreatureDrawings breath that has to be written", function()
	it("writes a body that was moved, though its height is the same", function()
		writes(FASTEST)
		expect(writes(0)).toBe(false)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(3, 0, -10)))
		expect(writes(0)).toBe(true)
		expect(body.Position.X).toBeCloseTo(3, 4)
		expect(writes(0)).toBe(false)
	end)

	it("writes a body on the first frame it is shown", function()
		expect(writes(0)).toBe(true)
		expectBreath(0)
	end)

	it("writes a body that comes back from far away, though its height is the same", function()
		writes(FASTEST)
		expect(writes(FRAME, FAR_AWAY)).toBe(false)
		expect(writes(0)).toBe(true)
		expectBreath(FASTEST)
	end)

	it("writes a body that sleeps again, though its height is the same", function()
		writes(0)
		CreatureDrawings.play(drawing, "Run")
		expect(writes(FRAME)).toBe(false)
		CreatureDrawings.play(drawing, "Sleep")
		expect(writes(0)).toBe(true)
		expectBreath(0)
	end)
end)

describe("CreatureDrawings breaths of many", function()
	-- The heights three sleepers side by side have now, and whether any two of them are the same.
	local function areApart(all: { Model }): boolean
		CreatureDrawings.step(BREATH.Inhale / 2, HERE)
		local heights = {}
		for _, one in all do
			table.insert(heights, (one:FindFirstChild("SleepBody") :: BasePart).Size.Y)
		end
		local least = CreatureView.BreathStep
		return math.abs(heights[1] - heights[2]) > least
			and math.abs(heights[2] - heights[3]) > least
			and math.abs(heights[1] - heights[3]) > least
	end

	local function pen(): { Model }
		local all = { drawing }
		for index = 1, 2 do
			local spec = { name = "beast", species = "sleeper", clip = "Sleep" }
			local made = assert(CreatureDrawings.build(spec), "expected a drawing")
			made:PivotTo(CFrame.new(HERE + Vector3.new(4 * index, 0, -10)))
			made.Parent = root
			table.insert(all, made)
		end
		return all
	end

	it("are not one: those drawn at once breathe each at its own moment", function()
		expect(areApart(pen())).toBe(true)
	end)

	it("nor do those that fall asleep at once, as a pen does at night", function()
		local all = pen()
		for _, clip in { "Run", "Sleep" } do
			for _, one in all do
				CreatureDrawings.play(one, clip)
			end
			if clip == "Run" then
				-- All of Awake, and a while of Run.
				CreatureDrawings.step(1.5, HERE)
				CreatureDrawings.step(1, HERE)
			end
		end
		expect(areApart(all)).toBe(true)
	end)
end)
