--!strict
-- Tests for Poses near a sleeping beast: the body of whoever tiptoes, on every kind of avatar, the hand at
-- the lips of whoever stands there, and the body back once they are far.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PoseSteps = require(ReplicatedStorage.Tests.client.Controllers.Poses.PoseSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest
local itWhereTheEngineSteps = PoseSteps.itWhereTheEngineSteps

local WALKER = PoseSteps.Player

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function walkerOf(rig: string): Model
	harness.players[WALKER] = Instance.new("Folder")
	return PoseSteps.avatarOf(harness, WALKER, rig)
end

-- How far the right hand of `character` is from its place under the chin.
local function missOfChin(character: Model): number
	local head = Avatars.placeOf(character, "Head")
	local face = head * Vector3.new(0, -0.85, -0.8)
	local arm = character:FindFirstChild("RightHand")
	if arm then
		return (Avatars.placeOf(character, "RightHand").Position - face).Magnitude
	end
	return (Avatars.placeOf(character, "Right Arm") * Vector3.new(0, -1, 0) - face).Magnitude
end

describe("Poses near a sleeping beast", function()
	for _, rig in PoseSteps.Rigs do
		itWhereTheEngineSteps(`has an avatar {rig} crouch, and ask for silence`, function()
			local character = walkerOf(rig)
			ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
			ClientHarness.check(harness)

			PoseSteps.play(harness, 1)
			local hip = if rig == "r6" then "Left Hip" else "LeftHip"
			expect(PoseSteps.turnOf(character, hip)).toBeGreaterThan(8)
			expect(missOfChin(character)).toBeGreaterThan(0.9)

			PoseSteps.play(harness, 2)
			expect(missOfChin(character)).toBeLessThan(0.75)
		end)

		itWhereTheEngineSteps(`gives the body of an avatar {rig} back once it is far`, function()
			local character = walkerOf(rig)
			local beast = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
			ClientHarness.check(harness)
			PoseSteps.play(harness, 1)

			beast:Destroy()
			PoseSteps.play(harness, 1)

			PoseSteps.expectAtRest(character)
		end)
	end
end)

describe("Poses with a finger at the lips", function()
	local function finger(): BasePart?
		return harness.viewRoot:FindFirstChild("Finger", true) :: BasePart?
	end

	it("shows it while they ask for silence, and takes it back as the arm goes", function()
		walkerOf("r15")
		local beast = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		ClientHarness.check(harness)
		PoseSteps.play(harness, 1)
		expect(finger()).toBeNil()

		PoseSteps.play(harness, 1.8)
		local whole = assert(finger(), "expected a finger").Size.Y

		beast:SetAttribute("State", "Gone")
		beast:Destroy()
		-- Until the next look nobody knows; from there on it goes with the pose.
		local least = whole
		for _ = 1, 20 do
			harness.frame:Fire(0.03)
			local now = finger()
			least = if now then math.min(least, now.Size.Y) else least
		end
		expect(least).toBeLessThan(whole * 0.7)
		expect(finger()).toBeNil()
	end)

	it("leaves none behind when they die", function()
		local character = walkerOf("r6")
		ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		ClientHarness.check(harness)
		PoseSteps.play(harness, 2.8)
		expect(finger()).never.toBeNil()

		local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
		humanoid.Health = 0
		PoseSteps.play(harness, 0.4)

		expect(finger()).toBeNil()
	end)
end)
