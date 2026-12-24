--!strict
-- Tests for the size of a beast's drawing: as its creature and as its blocks, still, asleep and
-- over the server's body.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local ASLEEP = assert(FakeSleeper.Asleep, "expected a sleeping body")
-- The first draws with a creature, the second with its sleeping body and the last with blocks.
local DRAWN = { "meadow_common", "meadow_uncommon", "swamp_common" }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeCreature, meadow_uncommon = FakeSleeper }
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function built(species: string, size: string?, clip: string?): Model
	local drawing = ctx.BeastView.buildDrawing({
		name = "sized",
		species = species,
		size = size,
		clip = clip,
	})
	drawing:PivotTo(CFrame.new(harness.here + Vector3.new(0, 0, -10)))
	drawing.Parent = harness.viewRoot
	return drawing
end

local function part(drawing: Model, name: string): BasePart
	return assert(drawing:FindFirstChild(name), `no {name}`) :: BasePart
end

-- How far under the pivot of `drawing` the lower side of its part `name` is.
local function depthOf(drawing: Model, name: string): number
	local found = part(drawing, name)
	return drawing:GetPivot().Y - (found.Position.Y - found.Size.Y / 2)
end

describe("BeastView sizes", function()
	it("draws a small beast at 0.8 and a large one at 1.25", function()
		for _, species in DRAWN do
			local height = built(species, nil):GetExtentsSize().Y
			expect(built(species, "Small"):GetExtentsSize().Y / height).toBeCloseTo(0.8, 3)
			expect(built(species, "Large"):GetExtentsSize().Y / height).toBeCloseTo(1.25, 3)
		end
	end)

	it("draws an unknown size as normal", function()
		for _, species in DRAWN do
			local huge = built(species, "Huge")
			expect(huge:GetScale()).toBe(1)
			expect(huge:GetExtentsSize()).toEqual(built(species, nil):GetExtentsSize())
		end
	end)

	it("keeps the feet of every size on the ground", function()
		for size, scale in CreatureView.Sizes do
			local half = CreatureView.BodyHeight / 2 * scale
			expect(depthOf(built("meadow_uncommon", size), "SleepBody")).toBeCloseTo(half, 3)
			expect(depthOf(built("swamp_common", size), "Torso")).toBeCloseTo(half, 3)
		end
	end)

	it("stands a beast of the world on the ground of the server's body", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		model:SetAttribute("Species", "meadow_uncommon")
		model:SetAttribute("Size", "Large")
		local body = assert(model.PrimaryPart, "the beast has no body")
		body.Size = Vector3.new(3, 2, 4) * 1.25
		ClientHarness.check(harness)

		local drawing = assert(ctx.BeastView.drawingOf(model), "expected a drawing")
		expect(drawing:GetScale()).toBeCloseTo(1.25, 5)
		expect(depthOf(drawing, "SleepBody")).toBeCloseTo(1.25, 3)
	end)
end)

describe("BeastView sizes in motion", function()
	it("breathes and blows its bubble at its own scale", function()
		local drawing = built("meadow_uncommon", "Large", "Sleep")
		harness.frame:Fire(ASLEEP.Breaths.Sleep.Inhale)
		local body = part(drawing, "SleepBody")
		expect(body.Size:FuzzyEq(ASLEEP.Size * Vector3.new(1.015, 1.025, 1.015) * 1.25, 1e-3)).toBe(
			true
		)
		expect(depthOf(drawing, "SleepBody")).toBeCloseTo(1.25, 3)

		-- Half of the breath out later, two thirds of the way to the 0.3 studs it bursts at.
		harness.frame:Fire(1.2)
		local bubble = part(drawing, "Bubble")
		expect(bubble.Transparency).toBe(CreatureView.BubbleThrough)
		expect(bubble.Size.X).toBeCloseTo(2 * 0.2 * 1.25, 3)
	end)

	it("moves the pieces at the scale of the drawing", function()
		local normal, large =
			built("meadow_common", nil, "Run"), built("meadow_common", "Large", "Run")
		harness.frame:Fire(0.5)
		local pivot = normal:GetPivot().Position
		for _, name in { "Body", "Head", "Eyes" } do
			local wanted = (part(normal, name).Position - pivot) * 1.25
			expect((part(large, name).Position - pivot):FuzzyEq(wanted, 1e-3)).toBe(true)
		end
	end)

	it("follows whoever scales the drawing to fit it somewhere", function()
		local drawing = built("meadow_uncommon", "Large", "Sleep")
		harness.frame:Fire(0.1)
		drawing:ScaleTo(0.5)
		harness.frame:Fire(ASLEEP.Breaths.Sleep.Seconds - 0.1)
		expect(part(drawing, "SleepBody").Size:FuzzyEq(ASLEEP.Size * 0.5, 1e-3)).toBe(true)
		expect(depthOf(drawing, "SleepBody")).toBeCloseTo(0.5, 3)
	end)
end)

describe("BeastView sizes of a painted creature", function()
	it("draws its mesh as big as its size, awake, asleep and from afar", function()
		for size, scale in CreatureView.Sizes do
			local drawing = ctx.BeastView.buildDrawing({
				name = "painted",
				species = "meadow_uncommon",
				mutation = "Crystal",
				size = size,
				clip = "Idle",
			})
			drawing.Parent = harness.viewRoot
			-- The part does not say how big a SpecialMesh is drawn: its own Scale does.
			for _, name in { "Body", "Head", "FarSleep", "FarStand", "SleepBody" } do
				local mesh = part(drawing, name):FindFirstChildOfClass("SpecialMesh")
				local drawn = assert(mesh, `{name} is not painted`).Scale
				expect(drawn:FuzzyEq(Vector3.one * scale, 1e-4)).toBe(true)
			end
		end
	end)
end)
