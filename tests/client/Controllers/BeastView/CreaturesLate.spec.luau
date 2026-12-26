--!strict
-- Tests for BeastView while a species cannot be drawn as its creature: its meshes failed, or
-- they have not arrived yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

beforeEach(function()
	jest.resetModules()
end)

local late: ClientHarness.Harness

afterEach(function()
	ClientHarness.destroy(late)
end)

-- The drawing of `model`. Other beasts may be drawn in the same folder, so it is found by
-- its name and never by its place in the folder.
local function drawingOf(model: Model): Model
	local views = assert(late.viewRoot:FindFirstChild("BeastViews"), "no BeastViews folder")
	return assert(views:FindFirstChild(model.Name), `no drawing of {model.Name}`) :: Model
end

local function sleeping(): Model
	local model = ClientHarness.beast(late, "Sleeping", Vector3.new(10, 0, 0))
	ClientHarness.check(late)
	return model
end

describe("BeastView while a creature cannot be drawn", function()
	it("draws the blocks of a species whose mesh fails, without an error", function()
		late = ClientHarness.new()
		late.creatures = { meadow_common = FakeCreature }
		late.createMeshPart = function(): BasePart
			error("the mesh did not load")
		end
		ClientHarness.boot(late)
		task.wait()
		local drawing = drawingOf(sleeping())
		expect(drawing:FindFirstChild("FarSleep")).toBeNil()
		expect(drawing:FindFirstChild("Nose")).never.toBeNil()
	end)

	it("draws the blocks until the meshes arrive, and the creature from then on", function()
		late = ClientHarness.new()
		late.creatures = { meadow_common = FakeCreature }
		local arrived = false
		late.createMeshPart = function(meshId: string): BasePart
			while not arrived do
				task.wait()
			end
			local part = Instance.new("Part")
			part.Name = meshId
			return part
		end
		ClientHarness.boot(late)
		local mutated = ClientHarness.beast(late, "Sleeping", Vector3.new(14, 0, 0))
		mutated:SetAttribute("Mutation", "Golden")
		local model = sleeping()
		expect(drawingOf(model):FindFirstChild("FarSleep")).toBeNil()
		expect(drawingOf(mutated):FindFirstChild("MutationBand")).never.toBeNil()
		arrived = true
		-- The meshes arrive in their own threads: wait for the creature, not for a while.
		Stage.waitFor(function(): boolean
			ClientHarness.check(late)
			return drawingOf(model):FindFirstChild("FarSleep") ~= nil
		end)
		local drawing = drawingOf(model)
		expect(drawing:FindFirstChild("FarSleep")).never.toBeNil()
		expect(drawing:FindFirstChild("Nose")).toBeNil()
		-- One with a mutation leaves its blocks as well.
		expect(drawingOf(mutated):FindFirstChild("FarSleep")).never.toBeNil()
		expect(drawingOf(mutated):FindFirstChild("MutationBand")).toBeNil()
	end)
end)
