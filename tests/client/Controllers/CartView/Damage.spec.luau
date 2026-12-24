--!strict
-- Tests for the damage of a cart as every client draws it: the three steps of its cage, the chips that
-- jump at each, and the wreck it leaves when it breaks (spec 005, T012).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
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
local LIFE = 100

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Tells the client, as Carts/Rig does, that the cage of `model` holds `value` and loses `rate` a second
-- since `ago` seconds.
local function setCage(model: Model, value: number, rate: number, ago: number?)
	model:SetAttribute("Cage", value)
	model:SetAttribute("CageAt", harness.clock:now() - (ago or 0))
	model:SetAttribute("CageRate", rate)
	model:SetAttribute("CageMax", LIFE)
end

local function cart(value: number, rate: number, ago: number?, which: number?): Model
	local index = which or 1
	local model = Instance.new("Model")
	model.Name = "Cart"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Size = CartLooks.Looks[index].Size
	body.CFrame = CFrame.new(harness.here + Vector3.new(0, 0, 20))
	body.Parent = model
	model:SetAttribute("OwnerUserId", OWNER)
	model:SetAttribute("Index", index)
	model:SetAttribute("Slots", 2)
	model:SetAttribute("Mode", "out")
	setCage(model, value, rate, ago)
	CollectionService:AddTag(model, "Cart")
	model.Parent = harness.serverRoot
	ClientHarness.check(harness)
	return model
end

local function named(pattern: string): { Instance }
	local found = {}
	for _, item in harness.viewRoot:GetDescendants() do
		if string.match(item.Name, pattern) then
			table.insert(found, item)
		end
	end
	return found
end

local function damage(): { string }
	local names = {}
	for _, item in named("^Damage") do
		table.insert(names, item.Name)
	end
	return names
end

describe("CartView damage", function()
	it("shows one step at a time as the cage runs out, and none once it is whole", function()
		local model = cart(LIFE, 1)
		expect(damage()).toEqual({})

		for step, share in CartLooks.DamageAt do
			local before = #named("^Chip$")
			ClientHarness.advance(harness, LIFE * (1 - share) - (harness.clock:now() - 1000))
			expect(damage()).toEqual({ `Damage{step}` })
			expect(#named("^Chip$") > before).toBe(true)
		end

		setCage(model, LIFE, 0)
		task.wait()
		harness.frame:Fire(1 / 60)
		expect(damage()).toEqual({})
	end)

	it("throws no chips for a cart that comes in broken", function()
		cart(LIFE * 0.4, 0)

		expect(damage()).toEqual({ "Damage2" })
		expect(#named("^Chip$")).toBe(0)
	end)
end)

describe("CartView damage for who comes late", function()
	it("is the one the cage has now, not the one it had when the server told", function()
		-- It has lost 1 a second for the 60 seconds before this client saw it.
		cart(LIFE, 1, 60)

		expect(damage()).toEqual({ "Damage2" })
	end)
end)

describe("CartView wreck", function()
	it("leaves its wheels and its body when the cage ran out, for a moment", function()
		local model = cart(LIFE, 50)
		ClientHarness.advance(harness, 2)

		model:Destroy()
		ClientHarness.check(harness)

		expect(#named(`^Cart_{OWNER}$`)).toBe(0)
		expect(#named("^Wheel%d+$")).toBe(4)
		expect(#named("^Body1$")).toBe(1)
		expect(damage()).toEqual({ "Damage3" })
		for _ = 1, 40 do
			harness.frame:Fire(0.1)
		end
		expect(#named("^Wheel%d+$") + #named("^Body1$") + #named("^Chip$") + #damage()).toBe(0)
	end)
end)

describe("CartView wreck of a cart that rolled", function()
	it("lays each wheel flat with what glows on it, however far it had rolled", function()
		local model = cart(LIFE, 50, 0, 4)
		local body = model:FindFirstChild("Body") :: BasePart
		body.CFrame *= CFrame.new(0, 0, -2.4)
		ClientHarness.advance(harness, 2)

		model:Destroy()
		ClientHarness.check(harness)
		for _ = 1, 60 do
			harness.frame:Fire(1 / 60)
		end

		local wheels: { [string]: BasePart } = {}
		for _, item in named("^Wheel%d+$") do
			wheels[item.Name] = item :: any
		end
		local rolls = (CartFixture[4] :: CartModel.CartModel).Wheels
		for k, roll in rolls do
			local wheel = wheels[`Wheel{k}`]
			expect(math.abs(wheel.CFrame.RightVector.Y) > 0.95).toBe(true)
			for j, other in rolls do
				if other.Pivot == roll.Pivot then
					local apart = wheels[`Wheel{j}`].Position - wheel.Position
					expect(apart.Magnitude < 0.05).toBe(true)
				end
			end
		end
	end)
end)

describe("CartView without a wreck", function()
	it("leaves nothing of a cart whose body streams out, however little cage it has", function()
		local model = cart(0, 0)
		local body = model:FindFirstChild("Body") :: BasePart
		body:Destroy()
		ClientHarness.check(harness)

		expect(#named("^Wheel%d+$") + #named("^Chip$") + #damage()).toBe(0)
	end)

	it("leaves nothing of a cart that goes whole", function()
		local model = cart(LIFE * 0.6, 0)

		model:Destroy()
		ClientHarness.check(harness)

		expect(#named("^Wheel%d+$") + #named("^Chip$") + #damage()).toBe(0)
	end)
end)
