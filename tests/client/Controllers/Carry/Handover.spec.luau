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

-- `past` studs behind the middle of the delivery zone of the plot `index`.
local function deliverySpot(index: number, past: number): Vector3
	local zone = WorldLayout.plot(index).delivery.center
	return Vector3.new(zone.x, 3, zone.z + past)
end

local function isDrawn(drawing: Model): boolean
	return drawing:IsDescendantOf(harness.viewRoot)
end

describe("Carry handover", function()
	-- The zone is 6 studs deep: 7 behind its middle, whoever delivered has walked on.
	for _, case in { { plot = 2, past = 0 }, { plot = 7, past = 7 } } do
		it(
			`puts a beast delivered on plot {case.plot}, {case.past} studs on, down first`,
			function()
				local model, drawing = carriedAt(deliverySpot(case.plot, case.past))
				local held = drawing:GetPivot().Y

				vanish(model)
				play(DROP / 2)

				expect(isDrawn(drawing)).toBe(true)
				expect(drawing:GetPivot().Y).toBeLessThan(held - 0.8)

				play(DROP)
				expect(isDrawn(drawing)).toBe(false)
			end
		)
	end

	it("takes a beast that goes anywhere else out of the arms at once", function()
		local model, drawing = carriedAt(deliverySpot(2, -100))

		vanish(model)

		expect(isDrawn(drawing)).toBe(false)
	end)

	it("does not put down a beast that gets away at the delivery zone", function()
		local model, drawing = carriedAt(deliverySpot(2, 0))

		model:SetAttribute("State", "Loose")
		task.wait()

		expect(isDrawn(drawing)).toBe(false)
	end)
end)
