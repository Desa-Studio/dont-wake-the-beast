--!strict
-- Tests for CameraShot: it draws the camera back once, leaves it to the player, and gives their zoom back;
-- of two shots at once, the last one is seen and the other one goes on after it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local PULL: CameraShot.Look =
	{ Studs = 20, Pitch = -24, Seconds = 0.5, Turns = false, Yields = true }
local RUN: CameraShot.Look =
	{ Studs = 30, Pitch = -10, Seconds = 0.5, Turns = true, Yields = false }
local camera: Camera
local zoom: CameraShot.Zoom

-- Has the camera `studs` away from the player, looking at them from the side.
local function stand(studs: number)
	camera.CFrame = CFrame.lookAt(Vector3.new(studs, 0, 0), Vector3.zero)
end

local function pass(key: string)
	for _ = 1, 12 do
		CameraShot.step(key, 0.05)
	end
end

-- Has the camera come back from `key`, which stopped. How it does is in CameraShotReturn.spec.
local function comeBack(key: string)
	CameraShot.step(key, 1)
end

beforeEach(function()
	camera = Instance.new("Camera")
	camera.Focus = CFrame.identity
	stand(12)
	zoom = { CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 }
end)

afterEach(function()
	CameraShot.stop("run")
	CameraShot.stop("pull")
	for _, key in { "run", "pull" } do
		comeBack(key)
		CameraShot.step(key, 0)
	end
	camera:Destroy()
end)

describe("CameraShot", function()
	it("draws back and up without turning, and then lets the player come nearer", function()
		CameraShot.start("pull", camera, zoom, PULL)
		for _ = 1, 4 do
			CameraShot.step("pull", PULL.Seconds / 4)
		end
		expect(zoom.CameraMinZoomDistance).toBeCloseTo(PULL.Studs, 3)
		expect(camera.CFrame.LookVector.X).toBeLessThan(-0.9)
		expect(camera.CFrame.LookVector.Y).toBeCloseTo(math.sin(math.rad(PULL.Pitch)), 3)

		CameraShot.step("pull", 0.05)
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
	end)

	it("comes back as near as it was and gives the limits back", function()
		CameraShot.start("pull", camera, zoom, PULL)
		pass("pull")
		stand(PULL.Studs)

		CameraShot.stop("pull")
		comeBack("pull")
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
		CameraShot.step("pull", 0.05)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
	end)

	it(
		"does not give the limits back in the step of another shot, which may come in the same frame",
		function()
			CameraShot.start("pull", camera, zoom, PULL)
			pass("pull")
			stand(PULL.Studs)
			CameraShot.stop("pull")
			comeBack("pull")
			CameraShot.step("run", 0.05)
			expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
		end
	)
end)

describe("CameraShot and who goes farther", function()
	it("brings back who went farther from a shot that does not yield", function()
		CameraShot.start("run", camera, zoom, RUN)
		pass("run")
		stand(45)
		CameraShot.stop("run")
		comeBack("run")
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
		CameraShot.step("run", 0.05)
	end)

	it("leaves who went farther on their own where they are", function()
		CameraShot.start("pull", camera, zoom, PULL)
		pass("pull")
		stand(45)

		CameraShot.stop("pull")
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
	end)
end)

describe("CameraShot with two shots", function()
	it("sees the last one, and then the first one again", function()
		CameraShot.start("pull", camera, zoom, PULL)
		pass("pull")
		stand(PULL.Studs)
		CameraShot.start("run", camera, zoom, RUN)
		-- The step of one that is not seen moves nothing.
		CameraShot.step("pull", 0.5)
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
		pass("run")
		stand(RUN.Studs)

		CameraShot.stop("run")
		comeBack("run")
		CameraShot.step("run", 0)
		pass("pull")
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
		expect(zoom.CameraMaxZoomDistance).toBe(128)

		-- It was the training that took the camera that far, not the player.
		CameraShot.stop("pull")
		comeBack("pull")
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)

	it("gives back what the player had before both, in any order", function()
		CameraShot.start("pull", camera, zoom, PULL)
		pass("pull")
		stand(PULL.Studs)
		CameraShot.start("run", camera, zoom, RUN)
		CameraShot.stop("pull")
		pass("run")
		stand(RUN.Studs)

		CameraShot.stop("run")
		comeBack("run")
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)
end)

describe("CameraShot started again", function()
	it("keeps the limits of the player when it follows another in the same frame", function()
		CameraShot.start("run", camera, zoom, RUN)
		pass("run")
		stand(RUN.Studs)
		CameraShot.stop("run")
		CameraShot.start("pull", camera, zoom, PULL)
		pass("pull")
		stand(PULL.Studs)

		CameraShot.stop("pull")
		comeBack("pull")
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
		CameraShot.step("pull", 0.05)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
	end)

	it("goes on with the same shot when it is started again", function()
		CameraShot.start("run", camera, zoom, RUN)
		pass("run")
		stand(RUN.Studs)
		CameraShot.start("run", camera, zoom, RUN)
		CameraShot.step("run", 0.05)
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
	end)
end)
