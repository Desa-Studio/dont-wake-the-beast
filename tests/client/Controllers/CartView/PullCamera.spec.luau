--!strict
-- Tests for the camera of who pulls a cart: farther the longer the cart, back when they leave it, and
-- never for who looks through their own eyes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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

-- How far the camera is taken for cart `index`.
local function farthest(index: number): number
	PullCamera.follow(zoom, index)
	PullCamera.step(CartLooks.Camera.Seconds)
	local studs = zoom.CameraMinZoomDistance
	PullCamera.follow(zoom, nil)
	PullCamera.step(0)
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
	PullCamera.follow(zoom, nil)
	PullCamera.step(0)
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
		PullCamera.follow(zoom, 5)
		PullCamera.step(CartLooks.Camera.Seconds)
		PullCamera.follow(zoom, nil)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
		PullCamera.step(0.05)
		expect(zoom).toEqual({ CameraMinZoomDistance = 0.5, CameraMaxZoomDistance = 128 })
	end)

	it("shows the next cart whole when it changes while they pull it", function()
		PullCamera.follow(zoom, 1)
		PullCamera.step(CartLooks.Camera.Seconds)
		PullCamera.follow(zoom, 2)
		PullCamera.step(CartLooks.Camera.Seconds)
		local far = CartLooks.Camera.Behind + CartLooks.Looks[2].Size.Z
		expect(zoom.CameraMinZoomDistance).toBeCloseTo(far, 3)
		PullCamera.follow(zoom, nil)
		expect(zoom.CameraMaxZoomDistance).toBeCloseTo(12, 3)
	end)

	it("leaves the first person alone", function()
		stand(0.5)
		PullCamera.follow(zoom, 5)
		PullCamera.step(CartLooks.Camera.Seconds)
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

	it("finds none of another player, parked or without a body", function()
		for _, other in { cart(8, "out", true), cart(7, "parked", true), cart(7, "out", false) } do
			expect(PullCamera.pulledBy(7, { other })).toBeNil()
		end
	end)
end)
