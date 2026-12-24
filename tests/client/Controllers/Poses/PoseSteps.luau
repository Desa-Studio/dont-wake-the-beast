--!strict
-- PoseSteps: what the specs of Poses share: time that goes by with the engine, and how a body is held.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local expect = JestGlobals.expect
local it = JestGlobals.it

type Harness = ClientHarness.Harness

local PoseSteps = {}

-- Joints are written in the simulation steps of the engine, which hidden Studio (the local gate) runs and
-- the cloud place of the CI does not, as in tests/shared/Infra/HumanoidEvents.
local ENGINE_STEPS = RunService:IsStudio()
PoseSteps.itWhereTheEngineSteps = if ENGINE_STEPS then it else it.skip
-- Another player of the server.
PoseSteps.Player = 8000000002
-- The kinds of avatar.
PoseSteps.Rigs = { "r15", "r6" }

-- The character of the player `userId`, of the kind `rig`.
function PoseSteps.avatarOf(harness: Harness, userId: number, rig: string): Model
	return if rig == "r6" then Avatars.r6(harness, userId) else Avatars.r15(harness, userId)
end

-- Lets `seconds` go by in frames, with what the engine does after each where it steps: a spec that waits
-- for a step anywhere else never ends.
function PoseSteps.play(harness: Harness, seconds: number)
	for _ = 1, math.ceil(seconds / 0.05) do
		harness.frame:Fire(0.05)
		if ENGINE_STEPS then
			RunService.PostSimulation:Wait()
		end
	end
end

-- How far the joint `name` of `character` is from rest, in degrees.
function PoseSteps.turnOf(character: Model, name: string): number
	local _, angle = Avatars.joint(character, name).Transform:ToAxisAngle()
	return math.deg(math.abs(angle))
end

-- Lets the engine step without a frame between, `times` over, with the joints as an animation that rests
-- leaves them each time: a slow device steps more often than it draws.
function PoseSteps.stepAlone(character: Model, name: string, times: number)
	for _ = 1, times do
		Avatars.joint(character, name).Transform = CFrame.identity
		RunService.PostSimulation:Wait()
	end
end

-- Expects nothing to move the body of `character` any more.
function PoseSteps.expectAtRest(character: Model)
	for _, joint in character:GetDescendants() do
		if joint:IsA("Motor6D") then
			expect(joint.Transform:FuzzyEq(CFrame.identity, 1e-3)).toBe(true)
		end
	end
end

-- How far the arm `side` of an R6 avatar passes from `target`: it is of one piece, so its hand goes past
-- a place that is nearer than its length.
local function missOfStiff(character: Model, side: string, target: Vector3): number
	local arm = Avatars.placeOf(character, `{side} Arm`)
	local at = arm:PointToObjectSpace(target)
	return (at - Vector3.new(0, math.clamp(at.Y, -1, 1), 0)).Magnitude
end

-- How far the worse hand of `character` is from its place, `right` or the same on the left, from the root.
function PoseSteps.missOf(character: Model, right: Vector3): number
	local isStiff = character:FindFirstChild("Torso") ~= nil
	local worst = 0
	for _, side in { "Left", "Right" } do
		local target = right * Vector3.new(if side == "Left" then -1 else 1, 1, 1)
		local miss = if isStiff
			then missOfStiff(character, side, target)
			else (Avatars.placeOf(character, `{side}Hand`).Position - target).Magnitude
		worst = math.max(worst, miss)
	end
	return worst
end

return PoseSteps
