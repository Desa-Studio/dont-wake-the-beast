--!strict
-- Tests for CartView with meshes, those of CartFixture: where each goes over the body the server
-- has, how the wheels turn, whose hands hold the handle and what is drawn until they come (spec 005).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local CartModel = require(ReplicatedStorage.Shared.Types.CartModel)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local CartFixture = require(script.Parent.CartFixture)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

jest.mock(ReplicatedStorage.Shared.Config.CartModels, function()
	return require(ReplicatedStorage.Tests.client.Controllers.CartView.CartFixture)
end)

local OWNER = 8000000002

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A cart as Carts/Rig builds it on the server, on the ground `offset` studs from where the player stands.
local function cart(index: number, offset: Vector3): (Model, BasePart)
	local size = CartLooks.Looks[index].Size
	local model = Instance.new("Model")
	model.Name = "Cart"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Transparency = 1
	body.Size = size
	body.CFrame = CFrame.new(harness.here + offset)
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

local function drawing(): Model
	local found = harness.viewRoot:FindFirstChild(`Cart_{OWNER}`, true)
	assert(found and found:IsA("Model"), "expected the cart to be drawn")
	return found
end

local function partOf(name: string): BasePart
	local part = drawing():FindFirstChild(name)
	assert(part and part:IsA("BasePart"), `expected the part {name}`)
	return part
end

local function modelOf(index: number): CartModel.CartModel
	return assert(CartFixture[index], `expected a model for cart {index}`)
end

local function gap(a: Vector3, b: Vector3): number
	return (a - b).Magnitude
end

describe("CartView with meshes", function()
	it("puts every mesh of the model over the body, only to be seen", function()
		ClientHarness.boot(harness)
		for index, model in CartFixture do
			local tagged, body = cart(index, Vector3.new(0, 0, 20))
			local first = model.Body[1]
			expect(gap(partOf("Body1").Position, body.CFrame * first.Offset) < 0.001).toBe(true)
			expect(partOf("Body1").Size).toEqual(first.Size)
			for k, wheel in model.Wheels do
				local at = body.CFrame * wheel.Mesh.Offset
				expect(gap(partOf(`Wheel{k}`).Position, at) < 0.001).toBe(true)
			end
			for k in model.Glow do
				expect(partOf(`Glow{k}`).Material).toBe(Enum.Material.Neon)
				expect(partOf(`Glow{k}`).Color.R).toBeCloseTo(CartLooks.Looks[index].Shine, 2)
			end
			for _, part in drawing():GetDescendants() do
				if part:IsA("BasePart") then
					expect(part.Anchored and not part.CanCollide and not part.CanQuery).toBe(true)
				end
			end
			tagged:Destroy()
			ClientHarness.check(harness)
		end
	end)

	it("rolls each wheel by the road its own size asks for", function()
		ClientHarness.boot(harness)
		local _, body = cart(1, Vector3.new(0, 0, 20))
		local wheel = modelOf(1).Wheels[1]

		-- A quarter of a turn forward, towards -z.
		body.CFrame *= CFrame.new(0, 0, -wheel.Radius * math.pi / 2)
		harness.frame:Fire(1 / 60)

		local up = body.CFrame:VectorToObjectSpace(partOf("Wheel1").CFrame.UpVector)
		expect(up.Z).toBeCloseTo(-1, 3)
		-- It turns on its axle, which stays where it was on the cart.
		local axle = partOf("Wheel1").CFrame * (wheel.Pivot - wheel.Mesh.Offset)
		expect(gap(axle, body.CFrame * wheel.Pivot) < 0.001).toBe(true)
	end)
end)

describe("CartView on the road", function()
	it("leans to each side as it rolls, with its wheels on the road", function()
		ClientHarness.boot(harness)
		local _, body = cart(1, Vector3.new(0, 0, 20))
		local look = CartLooks.Looks[1]
		local function lean(): number
			return math.deg(math.asin(partOf("Body1").CFrame.RightVector.Y))
		end
		expect(lean()).toBeCloseTo(0, 3)

		body.CFrame *= CFrame.new(0, 0, -look.SwayStuds / 4)
		harness.frame:Fire(1 / 60)
		expect(lean()).toBeCloseTo(look.Sway, 2)
		expect(partOf("Wheel1").CFrame.RightVector.Y).toBeCloseTo(0, 3)

		body.CFrame *= CFrame.new(0, 0, -look.SwayStuds / 2)
		harness.frame:Fire(1 / 60)
		expect(lean()).toBeCloseTo(-look.Sway, 2)
	end)
end)

describe("CartView and the handle", function()
	it(
		"keeps the bar in the hands of who pulls and the tongue aimed at it, in a turn too",
		function()
			ClientHarness.boot(harness)
			local root =
				ClientHarness.character(harness, OWNER, harness.here + Vector3.new(0, 2, 0))
			local index = 1
			local size = CartLooks.Looks[index].Size
			local _, body = cart(index, Vector3.new(0, 0, size.Z / 2 + 4))

			for _, turn in { 0, 70, -120 } do
				root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(turn), 0)
				harness.frame:Fire(1 / 60)

				local source, hand = modelOf(index), CartLooks.HandAt
				local hands = root.CFrame * CFrame.new(0, hand.Y, hand.Z)
				expect(gap(partOf("Grip").Position, hands * source.Grip.Offset) < 0.001).toBe(true)
				expect(partOf("Grip").CFrame.RightVector:Dot(root.CFrame.RightVector)).toBeCloseTo(
					1,
					3
				)
				local hitch = body.CFrame * Vector3.new(0, CartLooks.HitchHeight, -size.Z / 2)
				local aim = (hands.Position - hitch).Unit
				expect(partOf("Tongue").CFrame.LookVector:Dot(aim)).toBeCloseTo(1, 3)
			end
		end
	)
end)

describe("CartView and the handle nobody holds", function()
	it("rests on the ground when it is parked or its owner is far", function()
		ClientHarness.boot(harness)
		local root = ClientHarness.character(harness, OWNER, harness.here + Vector3.new(0, 2, 0))
		local model, body = cart(1, Vector3.new(0, 0, 7.5))
		-- In the hands it climbs from the cart; at rest its bar lies on the ground, where the body stands.
		local function isDown(): boolean
			local over = partOf("Grip").Position.Y - (body.Position.Y - body.Size.Y / 2)
			return math.abs(over - 0.25) < 0.1
		end
		expect(isDown()).toBe(false)

		model:SetAttribute("Mode", "parked")
		task.wait()
		harness.frame:Fire(1 / 60)
		expect(isDown()).toBe(true)

		model:SetAttribute("Mode", "out")
		task.wait()
		harness.frame:Fire(1 / 60)
		expect(isDown()).toBe(false)

		root.CFrame += Vector3.new(0, 0, -50)
		harness.frame:Fire(1 / 60)
		expect(isDown()).toBe(true)
	end)
end)

describe("CartView until the meshes come", function()
	it("draws blocks, and changes them for the meshes, on the road and on show", function()
		local waiting: { thread } = {}
		harness.createMeshPart = function(): BasePart
			table.insert(waiting, coroutine.running())
			coroutine.yield()
			return Instance.new("Part")
		end
		local context = ClientHarness.boot(harness)
		cart(1, Vector3.new(0, 0, 20))
		local shown = assert(context.CartView.display(1, CFrame.new(harness.here)))
		shown.Parent = harness.viewRoot
		expect(drawing():FindFirstChild("Bed")).never.toBeNil()
		expect(shown:FindFirstChild("Bed")).never.toBeNil()

		while #waiting > 0 do
			task.spawn(table.remove(waiting) :: thread)
		end
		ClientHarness.check(harness)

		expect(drawing():FindFirstChild("Bed")).toBeNil()
		expect(shown:FindFirstChild("Bed")).toBeNil()
		expect(partOf("Body1").Size).toEqual(modelOf(1).Body[1].Size)
		local body = shown:FindFirstChild("Body1") :: BasePart
		expect(body.Parent).toBe(shown)
		-- Its tongue stands up, or it would stick out of its stand.
		local tongue = shown:FindFirstChild("Tongue") :: BasePart
		expect(tongue.CFrame.LookVector.Y > 0.8).toBe(true)
		local ground = harness.here + Vector3.new(0, CartLooks.Looks[1].Size.Y / 2, 0)
		expect(gap(body.Position, ground + modelOf(1).Body[1].Offset) < 0.001).toBe(true)
	end)
end)
