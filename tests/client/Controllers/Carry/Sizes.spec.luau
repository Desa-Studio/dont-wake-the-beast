--!strict
-- Tests for Carry/Follow: how big a carried beast of each size is drawn: as different from the others as
-- on the ground, and never out of its room (decision D123).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local CarrySteps = require(ReplicatedStorage.Tests.client.Controllers.Carry.CarrySteps)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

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
		expect((CarrySteps.heldAs(harness, "meadow_common", "Large", false)):GetScale()).toBeCloseTo(
			1.25,
			4
		)
		expect((CarrySteps.heldAs(harness, "meadow_common", "Small", false)):GetScale()).toBeCloseTo(
			0.8,
			4
		)
	end)

	it("gives a large beast its own scale back from the cart to the arms", function()
		CarrySteps.cartWith(harness, Vector3.new(2, 2, 2), 1.5)
		local drawing, model = CarrySteps.heldAs(harness, "meadow_common", "Large", true)
		expect(drawing:GetScale() < 1).toBe(true)

		model:SetAttribute("CartSlot", nil)
		task.wait()
		harness.frame:Fire(1 / 60)

		expect(drawing:GetScale()).toBeCloseTo(1.25, 4)
		local root =
			assert(harness.roots[CarrySteps.carrier], "expected the carrier to stand there")
		CarrySteps.expectAtChest(drawing, root)
	end)
end)

-- Expects a small, a normal and a large beast of `species`, too big for their room, to be drawn as
-- different as they are on the ground.
local function expectSizes(species: string, inCart: boolean)
	local normal = (CarrySteps.heldAs(harness, species, nil, inCart)):GetScale()
	expect(normal < 1).toBe(true)
	for size, times in CreatureView.Sizes do
		expect((CarrySteps.heldAs(harness, species, size, inCart)):GetScale()).toBeCloseTo(
			normal * times,
			3
		)
	end
end

describe("Carry drawing of the three sizes of a beast that does not fit", function()
	it("tells them apart in a cart", function()
		CarrySteps.cartWith(harness, Vector3.new(4, 5, 4), 1.5)
		expectSizes("swamp_epic", true)
	end)

	it("tells them apart in the arms", function()
		expectSizes("swamp_epic", false)
	end)

	it("gives a Legendary, which is never large, the whole room", function()
		CarrySteps.cartWith(harness, Vector3.new(4, 5, 4), 1.5)
		local low, high =
			CarrySteps.cornersOf((CarrySteps.heldAs(harness, "meadow_legendary", nil, true)))
		local share = (high - low) / Vector3.new(4, 5, 4)

		expect(math.max(share.X, share.Y, share.Z)).toBeCloseTo(1, 1)
	end)
end)

describe("Carry drawing by size in a cart", function()
	it("draws a large beast no bigger than its seat, on its floor and in its middle", function()
		local body, slot = CarrySteps.cartWith(harness, Vector3.new(4, 5, 4), 1.5)
		local large = CarrySteps.heldAs(harness, "swamp_epic", "Large", true)
		harness.frame:Fire(1 / 60)

		local low, high = CarrySteps.cornersOf(large)
		local size = high - low
		expect(size.X <= 4.01 and size.Y <= 5.01 and size.Z <= 4.01).toBe(true)
		local middle, floor = (low + high) / 2, (body.CFrame * slot.CFrame).Position
		local found = Vector3.new(middle.X, low.Y, middle.Z)
		expect((found - floor).Magnitude < CarrySteps.breathStuds).toBe(true)
	end)
end)
