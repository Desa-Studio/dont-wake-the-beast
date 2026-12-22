--!strict
-- Tests for BeastView with creatures that have a model of their own: when it draws one and when
-- it keeps the blocks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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

local function drawingOf(model: Model): Model
	local views = assert(harness.viewRoot:FindFirstChild("BeastViews"), "no BeastViews folder")
	return assert(views:FindFirstChild(model.Name), `no drawing of {model.Name}`) :: Model
end

describe("BeastView with creatures", function()
	it("draws a species that has templates as its creature", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		ClientHarness.check(harness)
		local drawing = drawingOf(model)
		expect(drawing:FindFirstChild("Head")).never.toBeNil()
		expect(drawing:FindFirstChild("FarSleep")).never.toBeNil()
	end)

	it("keeps the blocks of a species without templates", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		model:SetAttribute("Species", "meadow_rare")
		ClientHarness.check(harness)
		expect(drawingOf(model):FindFirstChild("Horn")).never.toBeNil()
	end)

	it("keeps the blocks of a beast with a mutation", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		model:SetAttribute("Mutation", "Golden")
		ClientHarness.check(harness)
		expect(drawingOf(model):FindFirstChild("FarSleep")).toBeNil()
		expect(drawingOf(model):FindFirstChild("MutationBand")).never.toBeNil()
	end)

	it("keeps a creature over its body when the server moves it", function()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		ClientHarness.check(harness)
		local body = assert(model.PrimaryPart, "the beast has no body")
		body.CFrame = body.CFrame + Vector3.new(0, 0, 7)
		ClientHarness.check(harness)
		expect(drawingOf(model):GetPivot().Position:FuzzyEq(body.Position, 1e-3)).toBe(true)
	end)
end)

describe("BeastView.buildDrawing with creatures", function()
	it("hands the arms a creature that stays in its sleeping pose", function()
		local drawing = ctx.BeastView.buildDrawing({ name = "carried", species = "meadow_common" })
		expect(drawing:FindFirstChild("FarSleep")).never.toBeNil()
		-- With a mutation it is the blocks, which have no far mesh.
		local mutated = ctx.BeastView.buildDrawing({
			name = "carried",
			species = "meadow_common",
			mutation = "Golden",
		})
		expect(mutated:FindFirstChild("FarSleep")).toBeNil()
	end)

	it("hands the arms the sleeping body of a creature that has one", function()
		local drawing =
			ctx.BeastView.buildDrawing({ name = "carried", species = "meadow_uncommon" })
		local body = assert(drawing:FindFirstChild("SleepBody"), "no sleeping body") :: BasePart
		expect(body.Transparency).toBe(0)
		expect(drawing:FindFirstChild("Head")).toBeNil()
	end)
end)

describe("BeastView with a creature that has a sleeping body", function()
	it("draws a beast that wakes in somebody's arms with its pieces", function()
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(10, 0, 0))
		model:SetAttribute("Species", "meadow_uncommon")
		ClientHarness.check(harness)
		model:SetAttribute("State", "Loose")
		model:SetAttribute("Awake", true)
		ClientHarness.check(harness)
		local drawing = drawingOf(model)
		local wanted: { [string]: number } = { SleepBody = 1, SleepGlow = 1, Body = 0, Head = 0 }
		for name, transparency in wanted do
			local part = assert(drawing:FindFirstChild(name), `no {name}`) :: BasePart
			expect({ name, part.Transparency }).toEqual({ name, transparency })
		end
	end)
end)
