--!strict
-- Tests for the camera of a training: it turns behind the runner and goes away once, never past the
-- limits of the player, and leaves them as they were.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TreadmillEffects = require(ReplicatedStorage.Shared.Config.TreadmillEffects)
local RunCamera =
	require(StarterPlayer.StarterPlayerScripts.Client.Controllers.TreadmillView.RunCamera)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LOOK = TreadmillEffects.Camera
local camera: Camera
local zoom: RunCamera.Zoom

beforeEach(function()
	camera = Instance.new("Camera")
	-- As that of a player: a new one is another.
	camera.CameraType = Enum.CameraType.Custom
	-- Twelve studs away, looking at the runner from the side.
	camera.CFrame = CFrame.lookAt(Vector3.new(12, 0, 0), Vector3.zero)
	camera.Focus = CFrame.identity
	zoom = { CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 }
end)

afterEach(function()
	RunCamera.stop()
	-- To the end of the way back, and the limit the step after.
	RunCamera.step(1)
	RunCamera.step(0)
	camera:Destroy()
end)

local function pass(seconds: number)
	for _ = 1, math.ceil(seconds * 20) do
		RunCamera.step(0.05)
	end
end

describe("RunCamera", function()
	it("ends behind the runner, who faces -z, far enough to see the beast", function()
		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds)
		expect(zoom.CameraMinZoomDistance).toBeCloseTo(LOOK.Studs, 3)

		local look = camera.CFrame.LookVector
		expect(look.X).toBeCloseTo(0, 3)
		expect(look.Z).toBeLessThan(-0.9)
		expect(look.Y).toBeCloseTo(math.sin(math.rad(LOOK.Pitch)), 3)
	end)

	it("lets the player look around and come nearer once it is there", function()
		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds + 0.1)
		local own = CFrame.lookAt(Vector3.new(0, 5, -20), Vector3.zero)
		camera.CFrame = own

		-- The server starts the training again every tick.
		RunCamera.start(camera, zoom)
		pass(1)

		expect(camera.CFrame.LookVector.Z).toBeCloseTo(own.LookVector.Z, 3)
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
	end)
end)

describe("RunCamera on a phone", function()
	it("has a camera that keeps the turn, and gives the player theirs back", function()
		RunCamera.start(camera, zoom)
		-- The one of a phone follows the character: it undid the turn, and the sign of the plot was in the way.
		expect(camera.CameraType).toBe(Enum.CameraType.Track)
		pass(LOOK.Seconds + 0.1)
		RunCamera.start(camera, zoom)
		RunCamera.stop()
		expect(camera.CameraType).toBe(Enum.CameraType.Custom)
	end)

	it("leaves a film alone", function()
		camera.CameraType = Enum.CameraType.Scriptable
		RunCamera.start(camera, zoom)
		expect(camera.CameraType).toBe(Enum.CameraType.Scriptable)
		RunCamera.stop()
		expect(camera.CameraType).toBe(Enum.CameraType.Scriptable)
	end)
end)

describe("RunCamera zoom", function()
	it("gives the limits of the zoom back, and comes as near as it was", function()
		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds + 0.1)

		RunCamera.stop()
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)

		RunCamera.step(0.05)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
	end)

	it("gives them back also to who gets on again at once", function()
		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds + 0.1)
		RunCamera.stop()
		RunCamera.start(camera, zoom)
		RunCamera.stop()
		RunCamera.step(0.05)

		expect(zoom.CameraMinZoomDistance).toBe(0.5)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
	end)
end)

describe("RunCamera got on again", function()
	it("remembers where the player was when they get on again in the same frame", function()
		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds + 0.1)
		camera.CFrame = CFrame.new(0, 0, LOOK.Studs)
		RunCamera.stop()
		RunCamera.start(camera, zoom)
		RunCamera.stop()

		-- The whole way back (Infra/CameraShot).
		RunCamera.step(1)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)

	it("remembers it too when they get on again on the way back", function()
		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds + 0.1)
		camera.CFrame = CFrame.new(0, 0, LOOK.Studs)
		RunCamera.stop()
		pass(0.15)
		camera.CFrame = CFrame.new(0, 0, 16)
		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds + 0.1)
		camera.CFrame = CFrame.new(0, 0, LOOK.Studs)
		RunCamera.stop()

		RunCamera.step(1)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)

	it("does not come nearer when the player was farther already", function()
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 0, 40), Vector3.zero)

		RunCamera.start(camera, zoom)
		pass(LOOK.Seconds + 0.1)

		expect(zoom.CameraMinZoomDistance).toBe(0.5)
	end)
end)
