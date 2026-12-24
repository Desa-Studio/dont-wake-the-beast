--!strict
-- Tests for the sleep of a beast drawn with blocks: its body breathes and it blows a bubble on its
-- snout, which goes when it wakes up, is far or does another clip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BREATH, BUBBLE = CreatureView.BlockBreath, CreatureView.Bubble

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function drawingOf(model: Model): Model
	return assert(ctx.BeastView.drawingOf(model), "expected a drawing")
end

-- A sleeping Gloomgator, drawn with blocks, `studs` from the camera.
local function gator(studs: number): Model
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(studs, 0, 0))
	model:SetAttribute("Species", "swamp_epic")
	task.wait()
	return model
end

-- The bubble of `drawing`, while it shows one.
local function bubbleOf(drawing: Model): BasePart?
	local bubble = drawing:FindFirstChild("Bubble")
	if bubble and bubble:IsA("BasePart") and bubble.Transparency == CreatureView.BubbleThrough then
		return bubble
	end
	return nil
end

local function bodyOf(drawing: Model): BasePart
	return assert(drawing.PrimaryPart, "the drawing has no body")
end

describe("BlockSleeper bubble", function()
	it("blows a bubble over a sleeping block beast", function()
		local drawing = drawingOf(gator(10))
		harness.frame:Fire(BREATH.Seconds - BUBBLE.Seconds / 2)
		local bubble = assert(bubbleOf(drawing), "expected a bubble")
		expect(bubble.Size.X).toBeCloseTo(BUBBLE.Radius, 3)
		-- On its snout, which is at the front.
		local at = drawing:GetPivot():PointToObjectSpace(bubble.Position)
		expect(at.X).toBeCloseTo(0, 2)
		expect(at.Z).toBeCloseTo(-6.9, 2)

		harness.frame:Fire(BUBBLE.Seconds / 4)
		expect(bubble.Size.X).toBeCloseTo(BUBBLE.Radius * 1.5, 3)
	end)

	it("bursts it at the end of the breath and blows it again in the next", function()
		local drawing = drawingOf(gator(10))
		harness.frame:Fire(BREATH.Seconds - 0.1)
		expect(bubbleOf(drawing)).never.toBeNil()
		harness.frame:Fire(0.2)
		expect(bubbleOf(drawing)).toBeNil()
		harness.frame:Fire(BREATH.Seconds - 0.2)
		expect(bubbleOf(drawing)).never.toBeNil()
		-- The same one: it is not made again.
		local count = 0
		for _, child in drawing:GetChildren() do
			count += if child.Name == "Bubble" then 1 else 0
		end
		expect(count).toBe(1)
	end)
end)

describe("BlockSleeper bubble that goes", function()
	it("takes it away when the beast wakes up", function()
		local model = gator(10)
		local drawing = drawingOf(model)
		local rest = bodyOf(drawing).Size
		harness.frame:Fire(BREATH.Inhale)
		expect(bubbleOf(drawing)).never.toBeNil()

		model:SetAttribute("State", "Loose")
		model:SetAttribute("Awake", true)
		task.wait()
		harness.frame:Fire(0.1)

		expect(bubbleOf(drawing)).toBeNil()
		expect(bodyOf(drawing).Size:FuzzyEq(rest, 1e-4)).toBe(true)
	end)

	it("blows none far from the camera", function()
		local drawing = drawingOf(gator(CreatureView.SwitchStuds + 10))
		harness.frame:Fire(BREATH.Seconds - 0.1)
		expect(bubbleOf(drawing)).toBeNil()
	end)
end)

-- How far over the pivot of `drawing` the block of its body starts.
local function baseOf(drawing: Model): number
	local body = bodyOf(drawing)
	return drawing:GetPivot():PointToObjectSpace(body.Position).Y - body.Size.Y / 2
end

describe("BlockSleeper breath", function()
	it("swells the body alone, slowly, and leaves the drawing where it is", function()
		local drawing = drawingOf(gator(10))
		local before: { [BasePart]: { any } } = {}
		for _, part in drawing:GetChildren() :: { any } do
			before[part] = { part.Size, part.CFrame }
		end
		local pivot, body = drawing:GetPivot(), bodyOf(drawing)
		local base = baseOf(drawing)
		harness.frame:Fire(BREATH.Inhale)

		local rest = before[body][1]
		expect(body.Size.Y / rest.Y).toBeCloseTo(1 + BREATH.Taller, 4)
		expect(body.Size.X / rest.X).toBeCloseTo(1 + BREATH.Wider, 4)
		-- It grows upwards: its base rests where it was, and so does the drawing.
		expect(baseOf(drawing)).toBeCloseTo(base, 4)
		expect(body.Position.Y).toBeGreaterThan(before[body][2].Y)
		expect((drawing:GetPivot().Position - pivot.Position).Magnitude).toBeCloseTo(0, 3)
		for part, was in before do
			expect(part == body or (part.CFrame == was[2] and part.Size == was[1])).toBe(true)
		end
	end)

	it("stays where it is breath after breath, and comes back to its rest", function()
		local drawing = drawingOf(gator(10))
		local body = bodyOf(drawing)
		local pivot, rest, size = drawing:GetPivot(), body.CFrame, body.Size
		for _ = 1, 400 do
			harness.frame:Fire(BREATH.Inhale / 8)
		end
		expect((drawing:GetPivot().Position - pivot.Position).Magnitude).toBeCloseTo(0, 3)

		ctx.BeastView.playDrawing(drawing, "Awake")
		expect((body.Position - rest.Position).Magnitude).toBeCloseTo(0, 3)
		expect(body.Size:FuzzyEq(size, 1e-4)).toBe(true)
	end)
end)

describe("BlockSleeper drawings of a peer", function()
	it("keeps still a drawing that was asked for without a clip", function()
		local still = ctx.BeastView.buildDrawing({ name = "still", species = "swamp_epic" })
		still:PivotTo(CFrame.new(harness.here))
		still.Parent = harness.viewRoot
		local rest = bodyOf(still).Size
		harness.frame:Fire(BREATH.Inhale)
		expect(bodyOf(still).Size).toEqual(rest)
		expect(bubbleOf(still)).toBeNil()
	end)

	it("sleeps and wakes a drawing a peer has, at its size", function()
		local spec = { name = "held", species = "swamp_epic", size = "Small", clip = "Sleep" }
		local held = ctx.BeastView.buildDrawing(spec)
		held:PivotTo(CFrame.new(harness.here))
		held.Parent = harness.viewRoot
		harness.frame:Fire(BREATH.Seconds - BUBBLE.Seconds / 2)
		expect(assert(bubbleOf(held), "no bubble").Size.X).toBeCloseTo(BUBBLE.Radius * 0.8, 3)
		ctx.BeastView.playDrawing(held, "Awake")
		expect(bubbleOf(held)).toBeNil()
		harness.frame:Fire(BREATH.Seconds - 0.1)
		expect(bubbleOf(held)).toBeNil()
	end)

	it("lets go of a drawing that is destroyed", function()
		local held = ctx.BeastView.buildDrawing({ name = "held", clip = "Sleep" })
		held:PivotTo(CFrame.new(harness.here))
		held.Parent = harness.viewRoot
		harness.frame:Fire(0.1)
		local body = bodyOf(held)
		local size = body.Size
		held:Destroy()
		task.wait()
		harness.frame:Fire(BREATH.Inhale)
		expect(body.Size).toEqual(size)
	end)
end)
