--!strict
-- Tests for Carry/Follow: every client draws a carried beast in its carrier's arms, or in the
-- slot of their cart.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CARRIER = 8000000002

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function drawingOf(model: Model): Model?
	local drawing = harness.viewRoot:FindFirstChild(model.Name, true)
	return if drawing and drawing:IsA("Model") then drawing else nil
end

-- A beast that `CARRIER` carries, standing with it at `position`.
local function carried(position: Vector3): (Model, BasePart)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Carrier", CARRIER)
	local root = ClientHarness.character(harness, CARRIER, position)
	ClientHarness.check(harness)
	return model, root
end

describe("Carry drawing", function()
	it("draws a carried beast at its carrier's chest and follows the carrier", function()
		local model, root = carried(harness.here + Vector3.new(0, 0, 20))

		local drawing = drawingOf(model)
		assert(drawing, "expected the carried beast to be drawn")
		local chest = root.CFrame * CFrame.new(BeastLook.CarryOffset)
		expect((drawing:GetPivot().Position - chest.Position).Magnitude < 0.01).toBe(true)

		root.CFrame = CFrame.new(harness.here + Vector3.new(10, 0, 20))
		harness.frame:Fire(1 / 60)
		local moved = root.CFrame * CFrame.new(BeastLook.CarryOffset)
		expect((drawing:GetPivot().Position - moved.Position).Magnitude < 0.01).toBe(true)
	end)

	it("drops the carried beast once it is delivered", function()
		local model = carried(harness.here)

		model:SetAttribute("State", "Penned")
		model:SetAttribute("Carrier", nil)
		ClientHarness.check(harness)

		expect(drawingOf(model)).toBeNil()
	end)

	it("drops the carried beast when its carrier's character goes", function()
		local model, root = carried(harness.here)

		harness.roots[CARRIER] = nil
		root:Destroy()
		harness.frame:Fire(1 / 60)

		expect(drawingOf(model)).toBeNil()
	end)
end)

-- How far, in degrees, the drawing of `model` is turned from its carrier's chest at `root`.
local function turnOf(model: Model, root: BasePart): number
	local drawing = assert(drawingOf(model), "expected the carried beast to be drawn")
	local chest = root.CFrame * CFrame.new(BeastLook.CarryOffset)
	local _, angle = chest:ToObjectSpace(drawing:GetPivot()):ToAxisAngle()
	return math.deg(angle)
end

-- Sets the Mood the server shows on `model` and lets one frame of `seconds` run.
local function moodFor(model: Model, mood: string, seconds: number)
	model:SetAttribute("Mood", mood)
	task.wait()
	harness.frame:Fire(seconds)
end

describe("Carry drawing by mood", function()
	it(
		"writhes a carried beast whose Mood is Restless and holds still one that is Asleep",
		function()
			local model, root = carried(harness.here)

			moodFor(model, "Restless", 0.1)
			local turn = turnOf(model, root)
			expect(turn > 1 and turn <= BeastLook.WritheDegrees + 0.01).toBe(true)

			moodFor(model, "Asleep", 0.1)
			expect(turnOf(model, root) < 0.01).toBe(true)
		end
	)
end)

describe("Carry drawing as the carrier changes", function()
	it("follows its carrier again after the carrier respawns", function()
		local model, root = carried(harness.here)

		root:Destroy()
		local respawned =
			ClientHarness.character(harness, CARRIER, harness.here + Vector3.new(30, 0, 0))
		ClientHarness.check(harness)
		harness.frame:Fire(1 / 60)

		expect(turnOf(model, respawned) < 0.01).toBe(true)
		local chest = respawned.CFrame * CFrame.new(BeastLook.CarryOffset)
		expect((assert(drawingOf(model)):GetPivot().Position - chest.Position).Magnitude < 0.01).toBe(
			true
		)
	end)

	it("stops drawing a carried beast whose carrier left", function()
		local model = carried(harness.here)

		model:SetAttribute("Carrier", nil)
		task.wait()
		harness.frame:Fire(1 / 60)

		expect(drawingOf(model)).toBeNil()
	end)

	it("does not look up its carrier's root every frame", function()
		carried(harness.here)
		local before = harness.lookups

		for _ = 1, 10 do
			harness.frame:Fire(1 / 60)
		end

		expect(harness.lookups).toBe(before)
	end)
end)

describe("Carry drawing in a cart", function()
	it("draws a beast in its carrier's cart slot", function()
		local cart = Instance.new("Model")
		cart.Name = "Cart"
		local body = Instance.new("Part")
		body.Name = "Body"
		body.Anchored = true
		body.CFrame = CFrame.new(harness.here + Vector3.new(0, 0, 28))
		local slot = Instance.new("Attachment")
		slot.Name = "Slot2"
		slot.CFrame = CFrame.new(0, 1.6, 1.5) * CFrame.Angles(0, math.rad(90), 0)
		slot.Parent = body
		body.Parent = cart
		cart:SetAttribute("OwnerUserId", CARRIER)
		CollectionService:AddTag(cart, "Cart")
		cart.Parent = harness.serverRoot
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
		model:SetAttribute("Carrier", CARRIER)
		model:SetAttribute("CartSlot", 2)
		ClientHarness.character(harness, CARRIER, harness.here)
		ClientHarness.check(harness)

		harness.frame:Fire(1 / 60)

		local drawing = assert(drawingOf(model), "expected the carried beast to be drawn")
		local seat = body.CFrame * slot.CFrame
		expect((drawing:GetPivot().Position - seat.Position).Magnitude < 0.01).toBe(true)
		expect(drawing:GetPivot().LookVector:Dot(seat.LookVector)).toBeCloseTo(1, 3)

		body.CFrame = CFrame.new(harness.here + Vector3.new(5, 0, 30))
		model:SetAttribute("Mood", "Restless")
		task.wait()
		harness.frame:Fire(0.1)

		local moved = body.CFrame * slot.CFrame
		expect((drawing:GetPivot().Position - moved.Position).Magnitude < 0.01).toBe(true)
		-- The cart shakes; the beast in it does not writhe on its own.
		expect(drawing:GetPivot().LookVector:Dot(moved.LookVector)).toBeCloseTo(1, 3)
	end)
end)
