--!strict
-- Tests for CartView with the blocks it draws a cart with while its meshes do not come (decision D77).
-- What it does with the meshes is in CartView/Models.spec.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWNER = 8000000002

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	-- The one of the modules that boot now, not the one of the test before.
	local Log = require(ReplicatedStorage.Shared.Infra.Log)
	jest.spyOn(Log, "warn").mockImplementation(function() end)
	harness.createMeshPart = function(): BasePart
		error("no such mesh")
	end
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A cart's model as Carts/Rig builds it on the server: an anchored body, so nothing moves it but
-- the test.
local function cart(index: number, at: CFrame): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "Cart"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Transparency = 1
	body.Size = CartLooks.Looks[index].Size
	body.CFrame = at
	body.Parent = model
	model.PrimaryPart = body
	model:SetAttribute("OwnerUserId", OWNER)
	model:SetAttribute("Index", index)
	model:SetAttribute("Slots", Carts.Carts[index].Slots)
	model:SetAttribute("Mode", "out")
	CollectionService:AddTag(model, "Cart")
	model.Parent = harness.serverRoot
	ClientHarness.check(harness)
	return model, body
end

local function drawing(): Model?
	local found = harness.viewRoot:FindFirstChild(`Cart_{OWNER}`, true)
	return if found and found:IsA("Model") then found else nil
end

local function partsNamed(model: Model, pattern: string): { BasePart }
	local found = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and string.match(item.Name, pattern) then
			table.insert(found, item)
		end
	end
	return found
end

local function bedOf(model: Model): BasePart
	local bed = model:FindFirstChild("Bed")
	assert(bed and bed:IsA("BasePart"), "expected the bed of the cart")
	return bed
end

describe("CartView", function()
	it("draws a cart with the look of its index and follows its body", function()
		local look = CartLooks.Looks[3]
		local _, body = cart(3, CFrame.new(harness.here + Vector3.new(0, 0, 20)))

		local drawn = assert(drawing(), "expected the cart to be drawn")
		local bed = bedOf(drawn)
		expect(bed.Size).toEqual(look.Size)
		expect(bed.Color).toEqual(look.Body)
		expect(#partsNamed(drawn, "^Wheel%d+$")).toBe(look.Wheels)
		-- Four beasts sit in two rows, each on its step.
		expect(#partsNamed(drawn, "^Step%d+$")).toBe(2)
		local rails = partsNamed(drawn, "^Rail")
		expect(#rails > 0).toBe(true)
		for _, rail in rails do
			expect(rail.Material).toBe(Enum.Material.Neon)
			expect(rail.Color).toEqual(look.Accent)
		end
		for _, part in drawn:GetDescendants() do
			if part:IsA("BasePart") then
				expect(part.Anchored and not part.CanCollide and not part.CanQuery).toBe(true)
			end
		end

		body.CFrame = CFrame.new(harness.here + Vector3.new(10, 0, 30))
			* CFrame.Angles(0, math.rad(45), 0)
		harness.frame:Fire(1 / 60)

		expect((bed.CFrame.Position - body.Position).Magnitude < 0.001).toBe(true)
		expect(bed.CFrame.LookVector:Dot(body.CFrame.LookVector)).toBeCloseTo(1, 3)
	end)
end)

describe("CartView motion", function()
	it("shakes the drawing while the cart is restless and leaves the body alone", function()
		local at = CFrame.new(harness.here + Vector3.new(0, 0, 20))
		local model, body = cart(1, at)
		local bed = bedOf(assert(drawing()))

		model:SetAttribute("Restless", true)
		task.wait()
		harness.frame:Fire(0.05)

		local off = (bed.CFrame.Position - body.Position).Magnitude
		expect(off > 0.001 and off <= CartLooks.ShakeStuds + 0.001).toBe(true)
		expect(body.CFrame).toEqual(at)

		model:SetAttribute("Restless", false)
		task.wait()
		harness.frame:Fire(0.05)

		expect((bed.CFrame.Position - body.Position).Magnitude < 0.001).toBe(true)
	end)

	it("rolls the wheels forward as the body goes forward, with a spoke that shows it", function()
		local at = CFrame.new(harness.here + Vector3.new(0, 0, 20))
		local _, body = cart(1, at)
		local drawn = assert(drawing())
		local wheel = partsNamed(drawn, "^Wheel1$")[1]
		local spoke = partsNamed(drawn, "^Spoke1$")[1]
		assert(spoke, "expected a spoke on the wheel")
		expect(spoke.Material).toBe(Enum.Material.Neon)

		body.CFrame = at * CFrame.new(0, 0, -1)
		harness.frame:Fire(1 / 60)

		-- Rolling towards the front (-Z), the top of a wheel turns to the front too.
		local up = body.CFrame:VectorToObjectSpace(wheel.CFrame.UpVector)
		expect(up.Z < -0.5).toBe(true)
		local spokeUp = body.CFrame:VectorToObjectSpace(spoke.CFrame.UpVector)
		expect(spokeUp:Dot(up)).toBeCloseTo(1, 3)
	end)
end)

describe("CartView at rest", function()
	it("leaves the drawing of a still cart where it is", function()
		local at = CFrame.new(harness.here + Vector3.new(0, 0, 20))
		cart(1, at)
		local bed = bedOf(assert(drawing()))
		harness.frame:Fire(1 / 60)
		local aside = at * CFrame.new(0, 50, 0)
		bed.CFrame = aside

		harness.frame:Fire(1 / 60)

		expect(bed.CFrame).toEqual(aside)
	end)
end)

describe("CartView mood and removal", function()
	it("pulses the accent in the danger tone while something in the cart is awake", function()
		local model = cart(1, CFrame.new(harness.here + Vector3.new(0, 0, 20)))
		local rail = partsNamed(assert(drawing()), "^Rail")[1]

		model:SetAttribute("Awake", true)
		task.wait()
		harness.frame:Fire(0.25)

		expect(rail.Color == CartLooks.Looks[1].Accent).toBe(false)

		model:SetAttribute("Awake", false)
		task.wait()
		harness.frame:Fire(1 / 60)

		expect(rail.Color).toEqual(CartLooks.Looks[1].Accent)
	end)

	it("takes the drawing down when the cart goes", function()
		local model = cart(2, CFrame.new(harness.here + Vector3.new(0, 0, 20)))
		expect(drawing()).never.toBeNil()

		model:Destroy()
		ClientHarness.check(harness)

		expect(drawing()).toBeNil()
	end)
end)
