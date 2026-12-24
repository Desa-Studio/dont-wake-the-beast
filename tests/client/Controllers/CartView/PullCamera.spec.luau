--!strict
-- Tests for the camera of who pulls a cart: farther the longer the cart, back when they leave it, and
-- never for who looks through their own eyes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local PullCamera =
	require(StarterPlayer.StarterPlayerScripts.Client.Controllers.CartView.PullCamera)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local own = Workspace.CurrentCamera
local camera: Camera
local zoom: CameraShot.Zoom

local function stand(studs: number)
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0, studs), Vector3.zero)
	camera.Focus = CFrame.identity
end

-- Pulls cart `index` until the camera gets where it shows it.
local function pull(index: number)
	PullCamera.step(zoom, index, 0)
	PullCamera.step(zoom, index, CartLooks.Camera.Seconds)
end

-- How far the camera is taken for cart `index`.
local function farthest(index: number): number
	pull(index)
	local studs = zoom.CameraMinZoomDistance
	PullCamera.step(zoom, PullCamera.LEFT, 0)
	PullCamera.step(zoom, PullCamera.LEFT, 0)
	return studs
end

beforeEach(function()
	camera = Instance.new("Camera")
	camera.Parent = Workspace
	Workspace.CurrentCamera = camera
	stand(12)
	zoom = { CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 }
end)

afterEach(function()
	PullCamera.step(zoom, PullCamera.LEFT, 0)
	PullCamera.step(zoom, PullCamera.LEFT, 0)
	Workspace.CurrentCamera = own
	camera:Destroy()
end)

describe("PullCamera", function()
	it("goes past the end of every cart, and farther for a longer one", function()
		local last = 12
		for index, look in CartLooks.Looks do
			local studs = farthest(index)
			expect(studs > last).toBe(true)
			expect(studs > CartLooks.TongueLength + look.Size.Z).toBe(true)
			last = studs
		end
	end)

	it("gives the zoom back when they leave the cart", function()
		pull(5)
		-- The camera script reads the limit after this frame: it has to be there still.
		PullCamera.step(zoom, PullCamera.LEFT, 0.05)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
		PullCamera.step(zoom, PullCamera.LEFT, 0.05)
		expect(zoom).toEqual({ CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 })
	end)

	it("shows the next cart whole when it changes while they pull it", function()
		pull(1)
		pull(2)
		local far = CartLooks.Camera.Behind + CartLooks.Looks[2].Size.Z
		expect(zoom.CameraMinZoomDistance).toBeCloseTo(far, 3)
		PullCamera.step(zoom, PullCamera.LEFT, 0.05)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)
end)

describe("PullCamera when the cart goes", function()
	it("does not come back while a better cart takes the place of the one they pull", function()
		pull(1)
		stand(CartLooks.Camera.Behind + CartLooks.Looks[1].Size.Z)
		-- The new one is out at once, and its body is looked for a few times a second.
		for _ = 1, 5 do
			PullCamera.step(zoom, nil, BeastLook.ViewCheckSeconds / 5)
			expect(zoom.CameraMaxZoomDistance).toBe(128)
		end
		PullCamera.step(zoom, 2, 0.05)
		expect(zoom.CameraMaxZoomDistance).toBe(128)
	end)

	it("comes back at once when they park it, and soon when it is gone", function()
		pull(1)
		PullCamera.step(zoom, PullCamera.LEFT, 0.05)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
		PullCamera.step(zoom, PullCamera.LEFT, 0.05)

		pull(1)
		for _ = 1, 10 do
			PullCamera.step(zoom, nil, CartLooks.Camera.Hold / 9)
			if zoom.CameraMaxZoomDistance < 128 then
				break
			end
		end
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)
end)

describe("PullCamera during a film", function()
	it("waits for the camera to be the player's again", function()
		camera.CameraType = Enum.CameraType.Scriptable
		stand(60)
		local at = camera.CFrame
		pull(5)
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
		expect(camera.CFrame).toBe(at)

		camera.CameraType = Enum.CameraType.Custom
		stand(12)
		pull(5)
		expect(zoom.CameraMinZoomDistance > 12).toBe(true)
		PullCamera.step(zoom, PullCamera.LEFT, 0.05)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)
end)

describe("PullCamera in first person", function()
	it("leaves the camera alone", function()
		stand(0.5)
		pull(5)
		expect(zoom.CameraMinZoomDistance).toBe(0.5)
	end)
end)

describe("PullCamera.pulledBy", function()
	-- A cart of player `owner`, in `mode`, with its body here or not.
	local function cart(owner: number, mode: string, isHere: boolean): PullCamera.Seen
		local model = Instance.new("Model")
		model:SetAttribute("OwnerUserId", owner)
		model:SetAttribute("Mode", mode)
		return { model = model, index = 3, body = if isHere then Instance.new("Part") else nil }
	end

	it("finds the own cart, out and with its body here", function()
		expect(PullCamera.pulledBy(7, { cart(8, "out", true), cart(7, "out", true) })).toBe(3)
	end)

	it("does not know yet without a body, or with only that of another player", function()
		for _, other in { cart(8, "out", true), cart(7, "out", false) } do
			expect(PullCamera.pulledBy(7, { other })).toBeNil()
		end
	end)

	it("knows that they left the one that is parked", function()
		expect(PullCamera.pulledBy(7, { cart(7, "parked", true) })).toBe(PullCamera.LEFT)
	end)
end)
