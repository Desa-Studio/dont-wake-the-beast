--!strict
-- Tests for CameraGlance: it shows a frame from elsewhere and gives the camera back, so that the feet and the
-- camera of the player never know (spec 009, L).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CameraGlance = require(ReplicatedStorage.Shared.Infra.CameraGlance)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local OWN = CFrame.lookAt(Vector3.new(0, 8, -13), Vector3.new(0, 3, 0))
local BACK = CFrame.lookAt(Vector3.new(0, 6, 8), Vector3.new(0, 6, -20))

local camera: Camera

beforeEach(function()
	camera = Instance.new("Camera")
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = OWN
end)

afterEach(function()
	CameraGlance.look(nil, 0)
	CameraGlance.show(camera)
	CameraGlance.giveBack(camera)
	camera:Destroy()
end)

local function isNear(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 0.01 and a.LookVector:Dot(b.LookVector) > 0.999
end

describe("CameraGlance", function()
	it("shows the frame from there and gives the camera back", function()
		CameraGlance.look(BACK, 1)
		CameraGlance.show(camera)
		expect(isNear(camera.CFrame, BACK)).toBe(true)
		CameraGlance.giveBack(camera)
		expect(isNear(camera.CFrame, OWN)).toBe(true)
	end)

	it("goes round level, always the same way", function()
		local turned, before = 0, OWN.LookVector
		for step = 1, 10 do
			CameraGlance.look(BACK, step / 10)
			CameraGlance.show(camera)
			local now = camera.CFrame
			expect(math.abs(now.RightVector.Y) < 0.01).toBe(true)
			local sign = before:Cross(now.LookVector).Y
			expect(turned == 0 or math.sign(sign) == turned or math.abs(sign) < 0.01).toBe(true)
			turned = if turned == 0 then math.sign(sign) else turned
			before = now.LookVector
			CameraGlance.giveBack(camera)
			-- The player looks around a little meanwhile.
			camera.CFrame *= CFrame.Angles(0, math.rad(if step % 2 == 0 then 2 else -2), 0)
		end
	end)

	it("tells a film where the player looks from, in the middle of it", function()
		CameraGlance.look(BACK, 1)
		CameraGlance.show(camera)
		expect(isNear(CameraGlance.ownOf(camera), OWN)).toBe(true)
		CameraGlance.giveBack(camera)
		expect(isNear(CameraGlance.ownOf(camera), OWN)).toBe(true)
	end)

	it("does nothing without a place to look from, nor over a film", function()
		CameraGlance.look(nil, 1)
		CameraGlance.show(camera)
		expect(isNear(camera.CFrame, OWN)).toBe(true)
		CameraGlance.giveBack(camera)

		camera.CameraType = Enum.CameraType.Scriptable
		CameraGlance.look(BACK, 1)
		CameraGlance.show(camera)
		expect(isNear(camera.CFrame, OWN)).toBe(true)
		CameraGlance.giveBack(camera)
	end)
end)
