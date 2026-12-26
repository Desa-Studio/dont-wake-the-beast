--!strict
-- Tests for the first pose of a body: whatever its player does first, no joint is left without a turn. Rig
-- writes them all, and one that is missing stops it halfway in every step.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Poses)
local PoseRules = require(ReplicatedStorage.Shared.Rules.PoseRules)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PoseSteps = require(ReplicatedStorage.Tests.client.Controllers.Poses.PoseSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local PLAYER = PoseSteps.Player
local ACTS = { "train", "pull", "carry", "sneak", "hush", "catch", "putDown", "fright" }
local JOINTS = { "Root", "Waist", "Neck" }
for _, side in { "Left", "Right" } do
	for _, joint in { "Shoulder", "Elbow", "Wrist", "Hip", "Knee", "Ankle" } do
		table.insert(JOINTS, side .. joint)
	end
end

local harness: ClientHarness.Harness
local Acts: any
local Blur: any
local Finger: any
local Rig: any

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	local poses = StarterPlayer.StarterPlayerScripts.Client.Controllers.Poses
	-- Reason: submodules of Poses, with no type of their own outside it.
	Acts, Blur = require(poses.Acts) :: any, require(poses.Blur) :: any
	Finger, Rig = require(poses.Finger) :: any, require(poses.Rig) :: any
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The body of `character`, which has done nothing before `act`, once the pose of that act is made.
-- Reason: the type of a body is that of a submodule of Poses.
local function bodyAt(character: Model, act: string): any
	local body = {
		act = act,
		root = character:FindFirstChild("HumanoidRootPart"),
		humanoid = character:FindFirstChildOfClass("Humanoid"),
		rig = Rig.take(character),
		blur = Blur.take(character),
		finger = Finger.take(character, harness.viewRoot),
		pose = PoseRules.straight(),
		weight = 1,
		phase = 0,
		seconds = 0,
		moving = 0,
		load = 0,
		air = 0,
		calm = 0,
		hands = Config.Carry.EmptyHands,
		sway = CFrame.identity,
		start = { hands = Config.Carry.EmptyHands, sway = CFrame.identity },
		owed = 0,
		isFar = false,
	}
	local news = { speed = 0, weight = 0, calms = false, trained = 0, held = 1 }
	Acts.step(body, news, 0.05)
	return body
end

describe("The first pose of a body", function()
	for _, rig in PoseSteps.Rigs do
		for _, act in ACTS do
			it(`has every joint of an avatar {rig} turned for {act}`, function()
				local character = PoseSteps.avatarOf(harness, PLAYER, rig)
				local body = bodyAt(character, act)

				for _, name in JOINTS do
					expect({ name, typeof(body.pose.turns[name]) }).toEqual({ name, "CFrame" })
				end
			end)

			it(`goes on an avatar {rig} for {act}, half and whole`, function()
				local body = bodyAt(PoseSteps.avatarOf(harness, PLAYER, rig), act)

				for _, weight in { 0.5, 1 } do
					expect(function()
						Rig.write(body.rig, body.pose, weight)
					end).never.toThrow()
				end
			end)
		end

		it(`puts the hand of an avatar {rig} under the chin when it asks for silence`, function()
			local character = PoseSteps.avatarOf(harness, PLAYER, rig)
			local body = bodyAt(character, "hush")

			Rig.write(body.rig, body.pose, 1)

			local head = Avatars.placeOf(character, "Head")
			local hand = if rig == "r6"
				then Avatars.placeOf(character, "Right Arm") * Vector3.new(0, -1, 0)
				else Avatars.placeOf(character, "RightHand").Position
			expect((hand - head * Vector3.new(0, -0.85, -0.8)).Magnitude).toBeLessThan(0.75)
		end)
	end
end)
