--!strict
-- Tests for Carry/Handover: a beast that leaves the arms as the server takes it out of the world goes
-- down to the ground first where beasts are delivered, and is gone at once anywhere else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PosesConfig = require(ReplicatedStorage.Shared.Config.Poses)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local CarrySteps = require(ReplicatedStorage.Tests.client.Controllers.Carry.CarrySteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local DROP = PosesConfig.Moments.DropSeconds

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function play(seconds: number)
	for _ = 1, math.ceil(seconds / 0.05) do
		harness.frame:Fire(0.05)
	end
end

-- A beast in the arms of a carrier at `position`, off the ground, and its drawing.
local function carriedAt(position: Vector3): (Model, Model)
	harness.here = position
	Avatars.r15(harness, CarrySteps.carrier)
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Carrier", CarrySteps.carrier)
	ClientHarness.check(harness)
	play(1)
	local drawing = harness.viewRoot:FindFirstChild(model.Name, true)
	assert(drawing and drawing:IsA("Model"), "expected the carried beast to be drawn")
	return model, drawing
end

-- Takes `model` away as the server does with one it pens or drops: its new state never gets here.
local function vanish(model: Model)
	model.Parent = nil
	task.wait()
end

local function deliverySpot(): Vector3
	local zone = WorldLayout.plot(2).delivery.center
	return Vector3.new(zone.x, 3, zone.z)
end

describe("Carry handover", function()
	it("puts a beast that goes at the delivery zone on the ground first", function()
		local model, drawing = carriedAt(deliverySpot())
		local held = drawing:GetPivot().Y

		vanish(model)
		play(DROP / 2)

		expect(drawing:IsDescendantOf(harness.viewRoot)).toBe(true)
		expect(drawing:GetPivot().Y).toBeLessThan(held - 0.8)

		play(DROP)
		expect(drawing:IsDescendantOf(harness.viewRoot)).toBe(false)
	end)

	it("takes a beast that goes anywhere else out of the arms at once", function()
		local model, drawing = carriedAt(deliverySpot() - Vector3.new(0, 0, 100))

		vanish(model)

		expect(drawing:IsDescendantOf(harness.viewRoot)).toBe(false)
	end)
end)
