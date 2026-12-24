--!strict
-- Tests for TreadmillView with a model: the beast of a level is drawn from Config/TreadmillModels, its
-- belt slides and its parts move; without its meshes, it is drawn with blocks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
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
-- The one level of these tests with a model.
local LEVEL = 3

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.treadmillModels = { [LEVEL] = FakeTreadmill }
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Where the part `name` of plot 1 is from the middle of the base of its treadmill.
local function placeOf(name: string): { number }
	local at = harness.here + NEAR
	local offset = TreadmillScene.part(harness, 1, name).Position - Vector3.new(at.X, 0, at.Z)
	return {
		math.round(offset.X * 100) / 100,
		math.round(offset.Y * 100) / 100,
		math.round(offset.Z * 100) / 100,
	}
end

describe("TreadmillView model", function()
	it("draws the beast of its level where the server's treadmill stands", function()
		ClientHarness.boot(harness)
		TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)

		ClientHarness.check(harness)

		expect(placeOf("Body")).toEqual({ 0, 3, 0 })
		expect(TreadmillScene.part(harness, 1, "Body").Size).toEqual(FakeTreadmill.Body[1].Size)
		expect(placeOf("Glow")).toEqual({ 0, 6, -3 })
		expect(TreadmillScene.part(harness, 1, "Glow").Material).toBe(Enum.Material.Neon)
		expect(placeOf("Belt")).toEqual({ 0, 0.75, 1.35 })
		local view = assert(TreadmillScene.drawn(harness, 1), "expected the drawing")
		expect(view:FindFirstChild("Rail")).toBeNil()
		for _, item in view:GetChildren() do
			assert(item:IsA("BasePart"), "expected only parts")
			expect({ item.Anchored, item.CanCollide, item.CanQuery }).toEqual({ true, false, false })
		end
	end)

	it("moves its parts as its data says", function()
		ClientHarness.boot(harness)
		TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)
		ClientHarness.check(harness)

		-- The check moved it on already: half a second in all.
		harness.frame:Fire(0.5 - BeastLook.ViewCheckSeconds)

		-- The tail lies on its side, two studs from its pivot.
		local tail = placeOf("Tail")
		local reach = Vector3.new(tail[1], tail[2] - 1, tail[3] + 5).Magnitude
		expect(reach).toBeCloseTo(2, 1)
		expect(math.abs(tail[1]) > 1.5).toBe(true)
		-- The wheel has turned from up towards the back.
		local wheel = placeOf("Wheel")
		expect(wheel[1]).toBe(4)
		expect(wheel[3] > 0.5).toBe(true)
		expect(placeOf("Head")[2] > 5.4).toBe(true)
		expect(placeOf("Body")).toEqual({ 0, 3, 0 })
	end)
end)

describe("TreadmillView movement", function()
	it("slides the picture of the belt towards the back only under a runner", function()
		ClientHarness.boot(harness)
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)
		ClientHarness.check(harness)
		local texture = TreadmillScene.part(harness, 1, "Belt"):FindFirstChildOfClass("Texture")
		assert(texture, "expected the picture of the belt")
		expect(texture.StudsPerTileV).toBe(2)
		local before = texture.OffsetStudsV
		harness.frame:Fire(0.1)
		expect(texture.OffsetStudsV).toBe(before)

		TreadmillScene.treadmillOf(plot):SetAttribute("TrainingUserId", RUNNER)
		task.wait()
		harness.frame:Fire(0.1)

		expect(texture.OffsetStudsV - before).toBeCloseTo(Looks.BeltSpeed * 0.1, 3)
	end)

	it("keeps the beast still beyond MotionStuds", function()
		ClientHarness.boot(harness)
		TreadmillScene.plot(harness, 1, Vector3.new(0, 0, Looks.MotionStuds + 5), nil, LEVEL)
		ClientHarness.check(harness)
		local before = TreadmillScene.part(harness, 1, "Tail").Position

		harness.frame:Fire(0.5)

		expect(TreadmillScene.part(harness, 1, "Tail").Position == before).toBe(true)
		expect(TreadmillScene.part(harness, 1, "Body").CastShadow).toBe(false)

		harness.here += Vector3.new(0, 0, 20)
		ClientHarness.check(harness)
		harness.frame:Fire(0.5)

		expect(TreadmillScene.part(harness, 1, "Tail").Position == before).toBe(false)
		expect(TreadmillScene.part(harness, 1, "Body").CastShadow).toBe(true)
	end)
end)

describe("TreadmillView meshes", function()
	it("draws blocks until every mesh came, and then the beast", function()
		local waiting: thread? = nil
		harness.createMeshPart = function(meshId: string): BasePart
			if meshId == "mesh://Tail" then
				waiting = coroutine.running()
				coroutine.yield()
			end
			return Instance.new("Part")
		end
		ClientHarness.boot(harness)
		TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)
		ClientHarness.check(harness)
		expect(TreadmillScene.part(harness, 1, "Rail")).never.toBeNil()

		task.spawn(assert(waiting, "expected the tail to be asked for"))
		ClientHarness.check(harness)

		expect(TreadmillScene.part(harness, 1, "Tail")).never.toBeNil()
		local view = assert(TreadmillScene.drawn(harness, 1), "expected the drawing")
		expect(view:FindFirstChild("Rail")).toBeNil()
	end)
end)

describe("TreadmillView missing meshes", function()
	it(
		"keeps the blocks while one of its pictures is not there: without it the beast is grey",
		function()
			local asked: { string } = {}
			harness.preload = function(ids: { string }): boolean
				asked = ids
				return false
			end
			ClientHarness.boot(harness)
			TreadmillScene.plot(harness, 1, NEAR, nil, LEVEL)

			ClientHarness.check(harness)
			ClientHarness.check(harness)

			expect(TreadmillScene.part(harness, 1, "Rail")).never.toBeNil()
			expect(asked).toEqual({ FakeTreadmill.Belt.TextureId })
		end
	)

	it("keeps the blocks, with their belt, while a mesh fails", function()
		harness.createMeshPart = function(meshId: string): BasePart
			if meshId == "mesh://Tail" then
				error("in moderation")
			end
			return Instance.new("Part")
		end
		ClientHarness.boot(harness)
		TreadmillScene.plot(harness, 1, NEAR, RUNNER, LEVEL)

		ClientHarness.check(harness)
		ClientHarness.check(harness)

		expect(TreadmillScene.part(harness, 1, "Rail")).never.toBeNil()
		expect(#TreadmillScene.marks(harness, 1) > 0).toBe(true)
	end)
end)
