--!strict
-- Tests for Carry/Follow: a creature that wakes up in a cart stands in its seat, taller and longer
-- than curled up asleep, and is drawn as big as the room of the seat takes.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CARRIER = 8000000002
-- FakeSleeper is 1 stud tall asleep, which fits even large, and 2 standing, which does not.
local ROOM = Vector3.new(4, 1.5, 4)
-- The room is that of a large one; the others are drawn as much smaller as they are.
local STANDING_LARGE = ROOM.Y / FakeSleeper.FarStandSize.Y
local STANDING = STANDING_LARGE / CreatureView.Sizes.Large

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeSleeper }
	ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The floor of the one seat of a new cart of CARRIER.
local function seat(): Vector3
	local cart = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CFrame = CFrame.new(harness.here + Vector3.new(0, 0, 28))
	local slot = Instance.new("Attachment")
	slot.Name = "Slot1"
	slot.CFrame = CFrame.new(0, 1.5, 0)
	slot:SetAttribute("Room", ROOM)
	slot.Parent = body
	body.Parent = cart
	cart:SetAttribute("OwnerUserId", CARRIER)
	CollectionService:AddTag(cart, "Cart")
	cart.Parent = harness.serverRoot
	return slot.WorldPosition
end

-- A beast in `mood` that CARRIER carries in slot 1, of `size` if one is given, and its drawing.
local function seated(mood: string, size: string?): (Model, Model)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Species", "meadow_common")
	model:SetAttribute("Carrier", CARRIER)
	model:SetAttribute("CartSlot", 1)
	model:SetAttribute("Mood", mood)
	model:SetAttribute("Size", size)
	ClientHarness.character(harness, CARRIER, harness.here)
	ClientHarness.check(harness)
	local drawing = harness.viewRoot:FindFirstChild(model.Name, true)
	assert(drawing and drawing:IsA("Model"), "expected the carried beast to be drawn")
	return model, drawing
end

-- Shows `mood` on `model` and lets a frame run.
local function become(model: Model, mood: string)
	model:SetAttribute("Mood", mood)
	task.wait()
	harness.frame:Fire(1 / 60)
end

-- Expects `drawing` to stand at `scale`, on `floor` and in the middle of it.
local function expectStanding(drawing: Model, floor: Vector3, scale: number)
	expect(drawing:GetScale()).toBeCloseTo(scale, 4)
	local height = FakeSleeper.FarStandSize.Y * scale
	-- From far it shows the mesh of the whole creature standing, which says where its middle is.
	harness.here += Vector3.new(0, CreatureView.SwitchStuds * 1.5, 0)
	harness.frame:Fire(1 / 60)
	local mesh = drawing:FindFirstChild("FarStand") :: BasePart
	local middle = mesh.Position
	expect(mesh.Transparency).toBe(0)
	expect((middle - floor - Vector3.new(0, height / 2, 0)).Magnitude < 0.01).toBe(true)
end

describe("Carry drawing of a creature awake in a cart", function()
	it("fits it to the seat as it stands, and as it lies once it sleeps again", function()
		local floor = seat()
		local model, drawing = seated("Asleep")
		expect(drawing:GetScale()).toBeCloseTo(1, 4)

		become(model, "Awake")
		expectStanding(drawing, floor, STANDING)

		become(model, "Asleep")
		expect(drawing:GetScale()).toBeCloseTo(1, 4)
	end)

	it("fits one that was already awake", function()
		local floor = seat()
		local _, drawing = seated("Awake")
		harness.frame:Fire(1 / 60)

		expectStanding(drawing, floor, STANDING)
	end)

	it("fits a large one that is awake: it takes the whole room", function()
		local floor = seat()
		local model, drawing = seated("Awake", "Large")
		harness.frame:Fire(1 / 60)
		expectStanding(drawing, floor, STANDING_LARGE)

		-- Asleep it is 1.25 studs tall, which fits.
		become(model, "Asleep")
		expect(drawing:GetScale()).toBeCloseTo(1.25, 4)
	end)

	it("holds it as it lies when it goes back to the arms", function()
		seat()
		local model, drawing = seated("Awake")

		model:SetAttribute("CartSlot", nil)
		task.wait()

		expect(drawing:GetScale()).toBeCloseTo(1, 4)
	end)
end)
