--!strict
-- Tests for BeastView while a species cannot be drawn as its creature: its meshes failed, or
-- they have not arrived yet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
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

describe("BeastView while a creature cannot be drawn", function()
	local late: ClientHarness.Harness

	afterEach(function()
		ClientHarness.destroy(late)
	end)

	local function sleeping(): Model
		local model = ClientHarness.beast(late, "Sleeping", Vector3.new(10, 0, 0))
		ClientHarness.check(late)
		local views = assert(late.viewRoot:FindFirstChild("BeastViews"), "no BeastViews folder")
		return assert(views:FindFirstChild(model.Name), "no drawing") :: Model
	end

	it("draws the blocks of a species whose mesh fails, without an error", function()
		late = ClientHarness.new()
		late.creatures = { meadow_common = FakeCreature }
		late.createMeshPart = function(): BasePart
			error("the mesh did not load")
		end
		ClientHarness.boot(late)
		task.wait()
		local drawing = sleeping()
		expect(drawing:FindFirstChild("FarSleep")).toBeNil()
		expect(drawing:FindFirstChildWhichIsA("BillboardGui", true)).never.toBeNil()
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
		expect(sleeping():FindFirstChild("FarSleep")).toBeNil()
		arrived = true
		task.wait(0.1)
		ClientHarness.check(late)
		local views = assert(late.viewRoot:FindFirstChild("BeastViews"), "no BeastViews folder")
		local drawing = views:GetChildren()[1]
		expect(drawing:FindFirstChild("FarSleep")).never.toBeNil()
		expect(drawing:FindFirstChildWhichIsA("BillboardGui", true)).toBeNil()
	end)
end)
