--!strict
-- Tests for Carry/Follow with a mutated beast whose variant arrives while it is carried, in the
-- cart or in the arms: it is held as the bigger creature it has become.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeMutant = require(ReplicatedStorage.Tests.fakes.FakeMutant)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CARRIER = 8000000002
-- FakeMutant asleep is 1 stud tall painted, which fits, and 1.5 as its variant, which does not.
-- Standing it is 2 and then 2.5.
local ROOM = Vector3.new(4, 1.2, 4)
-- A large one takes the whole room, and a normal one this share of it.
local SHARE = 1 / CreatureView.Sizes.Large

local harness: ClientHarness.Harness
-- The meshes of Golden do not arrive while this is true.
local held: boolean

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeMutant }
	held = true
	harness.createMeshPart = function(meshId: string): BasePart
		while held and string.find(meshId, "Golden", 1, true) do
			task.wait()
		end
		local part = Instance.new("Part")
		part:SetAttribute("Mesh", meshId)
		return part
	end
	ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	held = false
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

-- A golden beast in `mood` that CARRIER carries, in slot 1 of their cart or in their arms, and its
-- drawing.
local function carried(mood: string, slot: number?): (Model, Model)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Mutation", "Golden")
	model:SetAttribute("Carrier", CARRIER)
	model:SetAttribute("CartSlot", slot)
	model:SetAttribute("Mood", mood)
	ClientHarness.character(harness, CARRIER, harness.here)
	ClientHarness.check(harness)
	local drawing = assert(harness.viewRoot:FindFirstChild(model.Name, true), "not carried")
	return model, drawing :: Model
end

local function meshOf(drawing: Model): unknown
	return (drawing:FindFirstChild("SleepBody") :: BasePart):GetAttribute("Mesh")
end

-- Lets the meshes arrive and a few frames run.
local function arrive()
	held = false
	for _ = 1, 5 do
		task.wait()
		harness.frame:Fire(1 / 60)
	end
end

-- Expects the mesh `name`, which `drawing` shows from far, to stand on `floor`, over the middle of it.
local function expectOn(drawing: Model, name: string, floor: Vector3, height: number)
	harness.here += Vector3.new(0, CreatureView.SwitchStuds * 1.5, 0)
	harness.frame:Fire(1 / 60)
	local part = drawing:FindFirstChild(name) :: BasePart
	expect(part.Transparency).toBe(0)
	local off = part.Position - floor - Vector3.new(0, height / 2, 0)
	expect(off.Magnitude).toBeLessThan(0.02)
end

describe("A mutated beast in a cart", function()
	it("changes in its seat, and is made to fit it as it is now", function()
		local floor = seat()
		local _, drawing = carried("Asleep", 1)
		local before = drawing:GetScale()

		arrive()

		expect(meshOf(drawing)).toBe("mesh://GoldenSleepBody")
		expect(drawing:GetScale()).toBeCloseTo(ROOM.Y * SHARE / 1.5, 2)
		expect(drawing:GetScale()).toBeLessThan(before)
		expectOn(drawing, "FarSleep", floor, ROOM.Y * SHARE)
	end)

	it("fits one that is awake as its variant stands", function()
		local floor = seat()
		local _, drawing = carried("Awake", 1)
		expect(drawing:GetScale()).toBeCloseTo(ROOM.Y * SHARE / 2, 4)

		arrive()

		expect(drawing:GetScale()).toBeCloseTo(ROOM.Y * SHARE / 2.5, 4)
		expectOn(drawing, "FarStand", floor, ROOM.Y * SHARE)
	end)

	it("still fits when it falls asleep again after its variant came while it was awake", function()
		seat()
		local model, drawing = carried("Awake", 1)
		arrive()

		model:SetAttribute("Mood", "Asleep")
		task.wait()
		harness.frame:Fire(1 / 60)

		-- Its variant lies 1.5 studs tall.
		expect(drawing:GetScale() * 1.5).toBeLessThanOrEqual(ROOM.Y + 0.01)
	end)
end)

describe("A mutated beast in the arms", function()
	it("is put down while its variant is on its way, and wears it on the ground", function()
		local model, drawing = carried("Asleep")
		model:SetAttribute("Carrier", nil)
		model:SetAttribute("State", "Sleeping")
		ClientHarness.check(harness)
		expect(#drawing:GetChildren()).toBe(0)

		arrive()

		local lying = harness.viewRoot:FindFirstChild(model.Name, true) :: Model
		expect(meshOf(lying)).toBe("mesh://GoldenSleepBody")
		expect(lying).never.toBe(drawing)
		-- Nothing is left of the one that was in the arms.
		expect(drawing.Parent).toBeNil()
		expect(#drawing:GetChildren()).toBe(0)
	end)
end)
