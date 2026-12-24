--!strict
-- Tests for how CameraShot takes the camera back: little by little, at once when there is no way to show,
-- and never against the player or a film.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local FAR, OWN = 20, 12
local LOOK: CameraShot.Look =
	{ Studs = FAR, Pitch = -24, Seconds = 0.5, Turns = false, Yields = true }
local isStill = CameraShot.isStill
local camera: Camera
local zoom: CameraShot.Zoom

local function stand(studs: number)
	camera.CFrame = camera.Focus * CFrame.new(0, 0, studs)
end

local function step(seconds: number)
	CameraShot.step("pull", seconds)
end

-- A shot from OWN that got to FAR and has just stopped.
local function leave()
	CameraShot.start("pull", camera, zoom, LOOK)
	step(LOOK.Seconds)
	step(0)
	stand(FAR)
	CameraShot.stop("pull")
end

beforeEach(function()
	CameraShot.isStill = function()
		return false
	end
	camera = Instance.new("Camera")
	camera.Focus = CFrame.identity
	stand(OWN)
	zoom = { CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 }
end)

afterEach(function()
	CameraShot.isStill = isStill
	camera.CameraType = Enum.CameraType.Custom
	CameraShot.stop("pull")
	step(1)
	step(0)
	camera:Destroy()
end)

-- That the camera is where the player had it in this very frame, and theirs in the next one.
local function expectAtOnce()
	expect(zoom.CameraMaxZoomDistance).toBeCloseTo(OWN, 3)
	step(0.01)
	expect(zoom.CameraMaxZoomDistance).toBe(128)
end

describe("CameraShot on its way back", function()
	it("comes nearer little by little, and gives the limit back once there", function()
		leave()
		local last = zoom.CameraMaxZoomDistance
		expect(last).toBeCloseTo(FAR, 3)
		for _ = 1, 6 do
			step(0.05)
			expect(zoom.CameraMaxZoomDistance < last).toBe(true)
			expect(last - zoom.CameraMaxZoomDistance < (FAR - OWN) / 3).toBe(true)
			last = zoom.CameraMaxZoomDistance
		end
		step(0.05)
		expect(last).toBeCloseTo(OWN, 1)
		step(0.05)
		expect(zoom).toEqual({ CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 })
	end)

	it("leaves the camera to who moves the zoom", function()
		leave()
		step(0.1)
		CameraShot.yield()
		expect(zoom.CameraMaxZoomDistance).toBe(128)
		step(0.1)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
	end)

	it("never turns the camera", function()
		leave()
		local own = CFrame.lookAt(Vector3.new(FAR, 3, 0), Vector3.zero)
		camera.CFrame = own
		step(0.1)
		expect(camera.CFrame).toBe(own)
	end)
end)

describe("CameraShot on its way back, with others", function()
	it("remembers how near it was when another shot starts on the way", function()
		leave()
		step(0.1)
		stand(16)
		CameraShot.start("pull", camera, zoom, LOOK)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
		step(LOOK.Seconds)
		stand(FAR)
		CameraShot.stop("pull")
		step(1)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(OWN, 3)
	end)

	it("comes only as near as the shot under the one that stopped", function()
		CameraShot.start(
			"cart",
			camera,
			zoom,
			{ Studs = 16, Pitch = 0, Seconds = 0.5, Turns = false, Yields = true }
		)
		CameraShot.step("cart", 0.5)
		stand(16)
		CameraShot.start("pull", camera, zoom, LOOK)
		step(LOOK.Seconds)
		step(0)
		stand(FAR)

		CameraShot.stop("pull")
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(FAR, 3)
		step(1)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(16, 3)
		step(0)
		expect(zoom.CameraMaxZoomDistance).toBe(128)

		stand(16)
		CameraShot.stop("cart")
		CameraShot.step("cart", 1)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(OWN, 3)
		CameraShot.step("cart", 0)
	end)
end)

describe("CameraShot on its way back in a film", function()
	it("waits for a film to end", function()
		leave()
		step(0.1)
		local limit = zoom.CameraMaxZoomDistance
		camera.CameraType = Enum.CameraType.Scriptable
		stand(60)
		step(1)
		expect(zoom.CameraMaxZoomDistance).toBe(limit)
		camera.CameraType = Enum.CameraType.Custom
		step(1)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(OWN, 3)
	end)
end)

describe("CameraShot back at once", function()
	it("does not move little by little for who asked for less motion", function()
		CameraShot.isStill = function()
			return true
		end
		leave()
		expectAtOnce()
	end)

	it("does not follow a player who died", function()
		local humanoid = Instance.new("Humanoid")
		humanoid.Health = 0
		camera.CameraSubject = humanoid
		leave()
		expectAtOnce()
	end)

	it("cuts the way short when the player dies", function()
		local humanoid = Instance.new("Humanoid")
		camera.CameraSubject = humanoid
		leave()
		step(0.05)
		humanoid.Health = 0
		step(0.05)
		expectAtOnce()
	end)

	it("does not go anywhere through a film", function()
		CameraShot.start("pull", camera, zoom, LOOK)
		step(LOOK.Seconds)
		camera.CameraType = Enum.CameraType.Scriptable
		stand(60)
		CameraShot.stop("pull")
		expectAtOnce()
	end)
end)

describe("CameraShot and a player who goes", function()
	it("cuts the way short when the player is somewhere else", function()
		leave()
		step(0.05)
		camera.Focus = CFrame.new(300, 0, 0)
		step(0.05)
		expectAtOnce()
	end)

	it("goes on while the player runs", function()
		leave()
		camera.Focus = CFrame.new(3, 0, 0)
		step(0.05)
		expect(zoom.CameraMaxZoomDistance > OWN + 1).toBe(true)
	end)
end)
