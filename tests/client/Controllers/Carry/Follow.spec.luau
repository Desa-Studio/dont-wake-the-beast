--!strict
-- Tests for Carry/Follow: every client draws a carried beast in its carrier's arms, or in the
-- slot of their cart.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local HoldRules = require(ReplicatedStorage.Shared.Rules.HoldRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CARRIER = 8000000002
-- How far a breath may move the side of a beast.
local BREATH_STUDS = 0.05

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

local function rootOf(): BasePart
	return assert(harness.roots[CARRIER], "expected the carrier to have a character")
end

-- A beast that `CARRIER` carries, standing with it at `position`.
local function carried(position: Vector3): (Model, BasePart)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Carrier", CARRIER)
	local root = ClientHarness.character(harness, CARRIER, position)
	ClientHarness.check(harness)
	return model, root
end

-- The least and the greatest corners of the parts of `drawing` that show, along the axes of the world.
local function cornersOf(drawing: Model): (Vector3, Vector3)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in drawing:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			for _, x in { -0.5, 0.5 } do
				for _, y in { -0.5, 0.5 } do
					for _, z in { -0.5, 0.5 } do
						local corner = part.CFrame * (part.Size * Vector3.new(x, y, z))
						low = low:Min(corner)
						high = high:Max(corner)
					end
				end
			end
		end
	end
	return low, high
end

-- Expects `drawing` to lie against the chest of the carrier at `root`, who faces -Z: across it, its
-- near side as far into it as Config/BeastLook says, and on the forearms. It is asleep, so its
-- breath moves its sides a little.
local function expectAtChest(drawing: Model, root: BasePart)
	local look = BeastLook.Hold
	local low, high = cornersOf(drawing)
	local near = Vector3.new((low.X + high.X) / 2, low.Y, high.Z) - root.Position
	local wanted = Vector3.new(0, look.Forearm, look.Overlap - look.BodyDepth)
	expect((near - wanted).Magnitude < BREATH_STUDS).toBe(true)
end

describe("Carry drawing", function()
	it("draws a carried beast at its carrier's chest and follows the carrier", function()
		local model, root = carried(harness.here + Vector3.new(0, 0, 20))

		local drawing = drawingOf(model)
		assert(drawing, "expected the carried beast to be drawn")
		harness.frame:Fire(1 / 60)
		expectAtChest(drawing, root)

		root.CFrame = CFrame.new(harness.here + Vector3.new(10, 0, 20))
		harness.frame:Fire(1 / 60)
		expectAtChest(drawing, root)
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

-- How far, in degrees, the drawing of `model` is turned from how the carrier at `root` holds it.
local function turnOf(model: Model, root: BasePart): number
	local drawing = assert(drawingOf(model), "expected the carried beast to be drawn")
	local chest = root.CFrame * HoldRules.pose(Vector3.one).beast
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
		expectAtChest(assert(drawingOf(model)), respawned)
	end)

	it("stops drawing a carried beast whose carrier left", function()
		local model = carried(harness.here)

		model:SetAttribute("Carrier", nil)
		task.wait()
		harness.frame:Fire(1 / 60)

		expect(drawingOf(model)).toBeNil()
	end)

	it("leaves the drawing alone while its carrier stands still", function()
		local model = carried(harness.here)
		harness.frame:Fire(1 / 60)
		local drawing = assert(drawingOf(model), "expected the carried beast to be drawn")
		local elsewhere = CFrame.new(harness.here + Vector3.new(0, 50, 0))

		drawing:PivotTo(elsewhere)
		harness.frame:Fire(1 / 60)

		local moved = (drawing:GetPivot().Position - elsewhere.Position).Magnitude
		expect(moved).toBeCloseTo(0, 2)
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

-- A cart of the carrier with one slot of `room` studs, its floor `up` studs over its middle.
local function cartWith(room: Vector3, up: number): (BasePart, Attachment)
	local cart = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CFrame = CFrame.new(harness.here + Vector3.new(0, 0, 28))
	local slot = Instance.new("Attachment")
	slot.Name = "Slot1"
	slot.CFrame = CFrame.new(0, up, 0)
	slot:SetAttribute("Room", room)
	slot.Parent = body
	body.Parent = cart
	cart:SetAttribute("OwnerUserId", CARRIER)
	CollectionService:AddTag(cart, "Cart")
	cart.Parent = harness.serverRoot
	return body, slot
end

describe("Carry drawing in the room of a slot", function()
	it("shrinks a big beast to the room and rests it on the floor of the slot", function()
		local room = Vector3.new(4, 5, 4)
		local body, slot = cartWith(room, 1.5)
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
		model:SetAttribute("Species", "swamp_epic")
		model:SetAttribute("Carrier", CARRIER)
		model:SetAttribute("CartSlot", 1)
		ClientHarness.character(harness, CARRIER, harness.here)
		ClientHarness.check(harness)
		harness.frame:Fire(1 / 60)

		local drawing = assert(drawingOf(model), "expected the carried beast to be drawn")
		local low, high = cornersOf(drawing)
		local size, floor = high - low, (body.CFrame * slot.CFrame).Position
		expect(size.X <= 4.01 and size.Y <= 5.01 and size.Z <= 4.01).toBe(true)
		expect(math.max(size.X, size.Z) > 3.5).toBe(true)
		expect(low.Y).toBeCloseTo(floor.Y, 1)
		expect((low.X + high.X) / 2).toBeCloseTo(floor.X, 1)
		expect((low.Z + high.Z) / 2).toBeCloseTo(floor.Z, 1)
	end)
end)

describe("Carry drawing of a big beast in the arms", function()
	local function big(slot: number?): Model
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
		model:SetAttribute("Species", "meadow_legendary")
		model:SetAttribute("Carrier", CARRIER)
		model:SetAttribute("CartSlot", slot)
		ClientHarness.character(harness, CARRIER, harness.here)
		ClientHarness.check(harness)
		harness.frame:Fire(1 / 60)
		return model
	end

	it("holds it against the chest of its carrier, no bigger than the arms can", function()
		local model = big(nil)

		local drawing = assert(drawingOf(model), "expected the beast to be drawn")
		expectAtChest(drawing, rootOf())
		local low, high = cornersOf(drawing)
		local size, room = high - low, BeastLook.CarryRoom
		-- It lies across the chest, so its length goes along X.
		expect(size.Z <= room.X + 0.01 and size.X <= room.Z + 0.01).toBe(true)
		expect(size.Y <= room.Y + 0.01).toBe(true)
	end)

	it("draws it bigger in the arms than in a cart", function()
		cartWith(Vector3.new(4, 5, 4), 1.5)
		local model = big(1)
		local drawing = assert(drawingOf(model), "expected the carried beast to be drawn")
		local inCart = drawing:GetScale()

		model:SetAttribute("CartSlot", nil)
		task.wait()

		expect(drawing:GetScale() > inCart).toBe(true)
	end)
end)

-- The drawing of a beast of `species` and `size` that CARRIER carries, in slot 1 if `inCart`.
local function heldAs(species: string, size: string?, inCart: boolean): (Model, Model)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Species", species)
	model:SetAttribute("Size", size)
	model:SetAttribute("Carrier", CARRIER)
	model:SetAttribute("CartSlot", if inCart then 1 else nil)
	ClientHarness.character(harness, CARRIER, harness.here)
	ClientHarness.check(harness)
	return assert(drawingOf(model), "expected the carried beast to be drawn"), model
end

describe("Carry drawing of a creature by size", function()
	-- Curled up in its sleeping body it fits the arms at any size; as blocks it would not.
	beforeEach(function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.creatures = { meadow_common = FakeSleeper }
		ClientHarness.boot(harness)
		task.wait()
	end)

	it("draws a beast that fits the arms at the scale of its size", function()
		expect((heldAs("meadow_common", "Large", false)):GetScale()).toBeCloseTo(1.25, 4)
		expect((heldAs("meadow_common", "Small", false)):GetScale()).toBeCloseTo(0.8, 4)
	end)

	it("gives a large beast its own scale back from the cart to the arms", function()
		cartWith(Vector3.new(2, 2, 2), 1.5)
		local drawing, model = heldAs("meadow_common", "Large", true)
		expect(drawing:GetScale() < 1).toBe(true)

		model:SetAttribute("CartSlot", nil)
		task.wait()
		harness.frame:Fire(1 / 60)

		expect(drawing:GetScale()).toBeCloseTo(1.25, 4)
		expectAtChest(drawing, rootOf())
	end)
end)

describe("Carry drawing by size in a cart", function()
	it("draws a large beast no bigger than its seat, on its floor and in its middle", function()
		local body, slot = cartWith(Vector3.new(4, 5, 4), 1.5)
		local normal = heldAs("swamp_epic", nil, true)
		local large = heldAs("swamp_epic", "Large", true)
		harness.frame:Fire(1 / 60)

		expect(normal:GetScale() < 1).toBe(true)
		expect(large:GetScale()).toBeCloseTo(normal:GetScale(), 3)
		local low, high = cornersOf(large)
		local middle, floor = (low + high) / 2, (body.CFrame * slot.CFrame).Position
		local found = Vector3.new(middle.X, low.Y, middle.Z)
		expect((found - floor).Magnitude < BREATH_STUDS).toBe(true)
	end)
end)
