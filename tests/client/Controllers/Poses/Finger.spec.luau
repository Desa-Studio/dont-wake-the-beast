--!strict
-- Tests for Finger, the part of Poses that shows the finger at the lips: no avatar has one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local Finger: any

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	-- Reason: a submodule of Poses, with no type of its own outside it.
	Finger = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Poses.Finger) :: any
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function fingerIn(): BasePart?
	return harness.viewRoot:FindFirstChild("Finger", true) :: BasePart?
end

describe("Finger", function()
	for _, rig in { "r15", "r6" } do
		it(`is before the mouth of an avatar {rig}, in the colour of its hand, and goes`, function()
			local character = if rig == "r6"
				then Avatars.r6(harness, 1)
				else Avatars.r15(harness, 1)
			local head = character:FindFirstChild("Head") :: BasePart
			local hand = character:FindFirstChild(if rig == "r6" then "Right Arm" else "RightHand")
			local skin = Color3.fromRGB(120, 80, 60);
			(hand :: BasePart).Color = skin
			local before = #character:GetDescendants()

			local finger = Finger.take(character, harness.viewRoot)
			expect(fingerIn()).toBeNil()

			Finger.show(finger, 1)
			local part = assert(fingerIn(), "expected a finger")
			local at = head.CFrame:PointToObjectSpace(part.Position)
			expect(at.Z).toBeLessThan(-head.Size.Z / 2)
			expect(math.abs(at.Y + head.Size.Y * 0.25)).toBeLessThan(0.25)
			expect(part.Color).toEqual(skin)
			expect(#character:GetDescendants()).toBe(before)

			Finger.show(finger, 0)
			expect(fingerIn()).toBeNil()
			Finger.show(finger, 1)
			Finger.release(finger)
			expect(fingerIn()).toBeNil()
		end)
	end
end)
