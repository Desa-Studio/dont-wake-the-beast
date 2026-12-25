--!strict
-- Tests for a Legendary asleep in the world, drawn as a colossus, which goes back to its size when somebody
-- gets it (spec 007, J4, H22).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local CarrySteps = require(ReplicatedStorage.Tests.client.Controllers.Carry.CarrySteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FRAME = 1 / 60

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A beast of `species` in `state`, and its drawing.
local function lying(species: string, state: string): (Model, Model)
	local model = ClientHarness.beast(harness, state, Vector3.new(20, 0, 0))
	model:SetAttribute("Species", species)
	-- Drawn anew as what it is now.
	model:SetAttribute("Mutation", "Golden")
	task.wait()
	ClientHarness.check(harness)
	return model, assert(ctx.BeastView.drawingOf(model), "expected the beast to be drawn")
end

-- How far under the body of `model` the lowest side of `drawing` is.
local function depthOf(model: Model, drawing: Model): number
	local low = CarrySteps.cornersOf(drawing)
	return (model.PrimaryPart :: BasePart).Position.Y - low.Y
end

-- Its carrier takes `model`: the drawing in their arms.
local function take(model: Model): Model
	ClientHarness.character(harness, CarrySteps.carrier, harness.here)
	model:SetAttribute("Carrier", CarrySteps.carrier)
	model:SetAttribute("State", "Carried")
	ClientHarness.check(harness)
	local drawing = harness.viewRoot:FindFirstChild(model.Name, true)
	assert(drawing and drawing:IsA("Model"), "expected the carried beast to be drawn")
	return drawing
end

describe("A sleeping Legendary", function()
	it("is a colossus, with its belly on the ground", function()
		local model, colossus = lying("meadow_legendary", "Sleeping")
		local usual, normal = lying("meadow_legendary", "Loose")

		local times = colossus:GetScale() / normal:GetScale()
		expect(times > 1.5 and times <= Wonders.Colossus.Times).toBe(true)
		-- Its middle is higher, by as much as it grew.
		local ground = depthOf(usual, normal)
		expect(math.abs(depthOf(model, colossus) - ground) < 0.35).toBe(true)
	end)

	it("keeps its place at the next looks", function()
		local _, colossus = lying("meadow_legendary", "Sleeping")
		local before = colossus:GetPivot()
		ClientHarness.check(harness)
		expect(colossus:GetPivot().Position.Y).toBeCloseTo(before.Position.Y, 3)
	end)

	it("has what is over it over the colossus", function()
		lying("meadow_legendary", "Sleeping")
		local colossus = ctx.BeastView.sleepingNear(100)[1]
		local _, high =
			CarrySteps.cornersOf(assert(harness.viewRoot:FindFirstChild("BeastViews")) :: any)
		expect(math.abs(colossus.position.Y + colossus.top - high.Y) < 0.5).toBe(true)
	end)

	it("leaves the others at their size", function()
		local _, epic = lying("swamp_epic", "Sleeping")
		expect(epic:GetScale()).toBe(1)
	end)
end)

describe("A Legendary somebody gets", function()
	it("shrinks to the size it is carried at", function()
		local model, colossus = lying("meadow_legendary", "Sleeping")
		local asleep = colossus:GetScale()
		local drawing = take(model)
		ClientHarness.advance(harness, FRAME)
		local first = drawing:GetScale()
		-- From as big as it was asleep, not from as many times what fits in the arms.
		expect(first < asleep and first > asleep * 0.75).toBe(true)

		for _ = 1, math.ceil(Wonders.Colossus.ShrinkSeconds / FRAME) + 1 do
			ClientHarness.advance(harness, FRAME)
		end
		local last = drawing:GetScale()
		expect(last < first).toBe(true)
		-- As big as one that was never a colossus.
		local loose = lying("meadow_legendary", "Loose")
		expect((take(loose)):GetScale()).toBeCloseTo(last, 3)
	end)

	it("shrinks as fast far from the camera, where it moves in one of every two frames", function()
		local model = lying("meadow_legendary", "Sleeping")
		local drawing = take(model)
		ClientHarness.advance(harness, FRAME)
		harness.here += Vector3.new(0, 2 * BeastLook.CarryEveryFrameStuds, 0)
		for _ = 1, math.ceil(Wonders.Colossus.ShrinkSeconds / FRAME) + 2 do
			ClientHarness.advance(harness, FRAME)
		end
		local last = drawing:GetScale()
		ClientHarness.advance(harness, 1)
		expect(drawing:GetScale()).toBeCloseTo(last, 4)
	end)

	it("shrinks against the chest, wherever its carrier looks", function()
		local places: { CFrame } = {}
		for turn = 0, 1 do
			-- Its tail is to one side: the middle of it is not over its pivot.
			local drawing = take((lying("swamp_legendary", "Sleeping")))
			local root = harness.roots[CarrySteps.carrier] :: BasePart
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, turn * math.pi / 2, 0)
			ClientHarness.advance(harness, FRAME)
			table.insert(places, (root.CFrame:ToObjectSpace(drawing:GetPivot())))
		end
		expect((places[1].Position - places[2].Position).Magnitude < 0.02).toBe(true)
	end)
end)

describe("A Legendary that shrank already", function()
	it("does not when its carrier comes into sight long after", function()
		local model = lying("meadow_legendary", "Sleeping")
		model:SetAttribute("Carrier", CarrySteps.carrier)
		model:SetAttribute("State", "Carried")
		for _ = 1, 10 do
			ClientHarness.check(harness)
		end
		local drawing = take(model)
		local before = drawing:GetScale()
		ClientHarness.advance(harness, 1)
		expect(drawing:GetScale()).toBeCloseTo(before, 4)
	end)

	it("does it once: not when another takes it", function()
		local model = lying("meadow_legendary", "Sleeping")
		take(model)
		model:SetAttribute("State", "Loose")
		ClientHarness.check(harness)
		local drawing = take(model)
		local before = drawing:GetScale()
		ClientHarness.advance(harness, 1)
		expect(drawing:GetScale()).toBeCloseTo(before, 4)
	end)
end)
