--!strict
-- Tests for TreadmillView while somebody trains: the beast opens its eyes and lets out its effects, more
-- in a higher level and none with few effects asked for; and a new treadmill is put up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TreadmillEffects = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local TreadmillScene =
	require(ReplicatedStorage.Tests.client.Controllers.TreadmillView.TreadmillScene)
local FakeTreadmill = require(ReplicatedStorage.Tests.fakes.FakeTreadmill)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local RUNNER = TreadmillScene.RUNNER
local NEAR = Vector3.new(0, 0, 10)
local LEVEL = 5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.treadmillModels = { [LEVEL] = FakeTreadmill, [LEVEL + 1] = FakeTreadmill }
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- How many emitters of the treadmill of plot 1 let particles out now.
local function emitting(): number
	local view = assert(TreadmillScene.drawn(harness, 1), "expected the drawing")
	local count = 0
	for _, item in view:GetDescendants() do
		count += if item:IsA("ParticleEmitter") and item.Enabled then 1 else 0
	end
	return count
end

-- Fires frames for `seconds`.
local function pass(seconds: number)
	for _ = 1, math.round(seconds * 20) do
		harness.frame:Fire(0.05)
	end
end

describe("TreadmillView eyes", function()
	it("opens the eyes of the beast while somebody trains", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)
		ClientHarness.check(harness)
		expect(TreadmillScene.part(harness, 1, "Lids").Transparency).toBe(0)

		TreadmillScene.treadmillOf(plot):SetAttribute("TrainingUserId", RUNNER)
		task.wait()
		pass(1)
		expect(TreadmillScene.part(harness, 1, "Lids").Transparency).toBe(1)

		TreadmillScene.treadmillOf(plot):SetAttribute("TrainingUserId", nil)
		task.wait()
		pass(0.1)
		expect(TreadmillScene.part(harness, 1, "Lids").Transparency).toBe(0)
	end)

	it("blinks now and then", function()
		TreadmillScene.plot(harness, 1, NEAR, RUNNER, LEVEL)
		ClientHarness.check(harness)

		local shut, open = 0, 0
		for _ = 1, math.round(2 * TreadmillEffects.BlinkEvery / 0.05) do
			harness.frame:Fire(0.05)
			if TreadmillScene.part(harness, 1, "Lids").Transparency == 0 then
				shut += 1
			else
				open += 1
			end
		end

		expect(shut).toBeGreaterThan(2)
		expect(open).toBeGreaterThan(10 * shut)
	end)
end)

describe("TreadmillView effects", function()
	it("lets them out only under a runner", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)
		ClientHarness.check(harness)
		expect(emitting()).toBe(0)

		TreadmillScene.treadmillOf(plot):SetAttribute("TrainingUserId", RUNNER)
		task.wait()
		pass(0.1)
		expect(emitting()).toBeGreaterThan(0)

		TreadmillScene.treadmillOf(plot):SetAttribute("TrainingUserId", nil)
		task.wait()
		pass(0.1)
		expect(emitting()).toBe(0)
	end)

	it("lets nothing out far from the camera", function()
		TreadmillScene.plot(harness, 1, Vector3.new(0, 0, 90), RUNNER, LEVEL)
		ClientHarness.check(harness)
		pass(0.1)

		expect(emitting()).toBe(0)
	end)

	it("puts them out with few effects asked for", function()
		TreadmillScene.plot(harness, 1, NEAR, RUNNER, LEVEL)
		ClientHarness.check(harness)
		pass(0.1)
		expect(emitting()).toBeGreaterThan(0)

		ctx.SettingsControls.setEffects("Low")
		task.wait()
		pass(0.1)

		expect(emitting()).toBe(0)
	end)
end)

describe("TreadmillView new treadmill", function()
	it("puts up the one of a higher level and leaves it in its size and place", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)
		ClientHarness.check(harness)
		local size = TreadmillScene.part(harness, 1, "Body").Size

		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL + 1)
		ClientHarness.check(harness)
		-- On its way: it goes over its size before it settles.
		expect(TreadmillScene.part(harness, 1, "Body").Size).never.toEqual(size)

		pass(TreadmillEffects.MountSeconds)

		local body = TreadmillScene.part(harness, 1, "Body")
		expect(body.Size).toEqual(size)
		expect(body.Position.Y).toBeCloseTo(3, 3)
		expect(TreadmillScene.part(harness, 1, "Wheel").Size).toEqual(Vector3.one)
	end)
end)

describe("TreadmillView change of treadmill", function()
	it("celebrates it, unless few effects were asked for", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)
		ClientHarness.check(harness)
		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL + 1)
		ClientHarness.check(harness)
		pass(TreadmillEffects.MountSeconds)
		expect(TreadmillScene.part(harness, 1, "EffectsHead")).never.toBeNil()

		ctx.SettingsControls.setEffects("Low")
		task.wait()
		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL)
		ClientHarness.check(harness)
		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL + 1)
		ClientHarness.check(harness)
		pass(TreadmillEffects.MountSeconds)
		local view = assert(TreadmillScene.drawn(harness, 1), "expected the drawing")
		expect(view:FindFirstChild("EffectsHead")).toBeNil()
	end)

	it("changes at once to a lower one, also while a new one is going up", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL + 1)
		ClientHarness.check(harness)
		local size = TreadmillScene.part(harness, 1, "Body").Size

		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL)
		ClientHarness.check(harness)
		expect(TreadmillScene.part(harness, 1, "Body").Size).toEqual(size)

		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL + 1)
		ClientHarness.check(harness)
		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL)
		ClientHarness.check(harness)
		expect(TreadmillScene.part(harness, 1, "Body").Size).toEqual(size)
	end)
end)
