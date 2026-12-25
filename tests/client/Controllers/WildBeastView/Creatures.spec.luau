--!strict
-- Tests for WildBeastView with a species that has a creature of its own: it runs on its own legs, on the
-- ground, and one drawn before its meshes arrived changes by itself.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FRAME = 1 / 60

local harness: ClientHarness.Harness
-- Whether the meshes may arrive: until then, making one waits.
local arrived: boolean

beforeEach(function()
	jest.resetModules()
	arrived = true
	harness = ClientHarness.new()
	harness.creatures = { canyon_rare = FakeSleeper }
	harness.createMeshPart = function(_meshId: string): BasePart
		while not arrived do
			task.wait()
		end
		return Instance.new("Part")
	end
end)

afterEach(function()
	arrived = true
	ClientHarness.destroy(harness)
end)

-- A wild beast that paces around where the player is, as Services/WildBeasts builds it.
local function wild()
	local model = Instance.new("Model")
	model.Name = "Wild1"
	local patrol: { [string]: number } = {
		CenterX = harness.here.X,
		CenterZ = harness.here.Z,
		Length = 80,
		Seconds = 10,
		Phase = 0,
	}
	for name, value in patrol do
		model:SetAttribute(name, value)
	end
	model:SetAttribute("Species", "canyon_rare")
	CollectionService:AddTag(model, "WildBeast")
	model.Parent = harness.serverRoot
	task.wait()
end

local function drawing(): Model
	local views = assert(harness.viewRoot:FindFirstChild("WildBeastViews"), "expected its folder")
	expect(#views:GetChildren()).toBe(1)
	return views:GetChildren()[1] :: Model
end

local function play(seconds: number)
	for _ = 1, math.round(seconds / FRAME) do
		ClientHarness.advance(harness, FRAME)
	end
end

local function isShown(name: string): boolean
	local part = drawing():FindFirstChild(name)
	return part ~= nil and part:IsA("BasePart") and part.Transparency < 1
end

describe("WildBeastView with a creature", function()
	it("runs on the legs of the creature, awake, and not on blocks", function()
		ClientHarness.boot(harness)
		task.wait()
		wild()
		play(1)

		expect(drawing():FindFirstChild("LegFrontLeft")).toBeNil()
		expect(isShown("SleepBody")).toBe(false)
		expect(isShown("Body")).toBe(true)
	end)

	it("keeps it on the ground and facing the way it goes", function()
		ClientHarness.boot(harness)
		task.wait()
		wild()
		for _, way in { 1, -1 } do
			play(if way == 1 then 2 else 5)
			local pivot = drawing():GetPivot()
			expect(pivot.Position.Y).toBeCloseTo(CreatureView.BodyHeight / 2, 3)
			expect(pivot.LookVector.X * way > 0.9).toBe(true)
		end
	end)

	it("changes from its blocks to its creature once the meshes arrive", function()
		arrived = false
		ClientHarness.boot(harness)
		task.wait()
		wild()
		play(0.5)
		expect(drawing():FindFirstChild("LegFrontLeft")).never.toBeNil()

		arrived = true
		local isChanged = Stage.waitFor(function(): boolean
			ClientHarness.advance(harness, FRAME)
			return drawing():FindFirstChild("LegFrontLeft") == nil
		end)
		play(0.5)

		expect(isChanged).toBe(true)
		expect(drawing():FindFirstChild("LegFrontLeft")).toBeNil()
		expect(isShown("Body")).toBe(true)
	end)
end)
