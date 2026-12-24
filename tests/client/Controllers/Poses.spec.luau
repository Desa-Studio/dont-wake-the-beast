--!strict
-- Tests for Poses: whoever trains or pulls a cart is held in the pose of it, with both kinds of avatar,
-- and has their body back once they stop, die or leave.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Poses)
local Avatars = require(ReplicatedStorage.Tests.client.Avatars)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local PLAYER = 8000000002
-- Joints are written in the simulation steps of the engine, which hidden Studio (the local gate) runs
-- and the cloud place of the CI does not, as in the specs of Carry/Arms.
local itWhereTheEngineSteps = if RunService:IsStudio() then it else it.skip

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The character of the player, of the kind `rig`.
local function avatarOf(rig: string): Model
	return if rig == "r6" then Avatars.r6(harness, PLAYER) else Avatars.r15(harness, PLAYER)
end

local function treadmillOf(runner: number?): Model
	local plot = Instance.new("Model")
	plot:SetAttribute("PlotIndex", 1)
	local treadmill = Instance.new("Model")
	treadmill.Name = "Treadmill"
	treadmill:SetAttribute("TrainingUserId", runner)
	treadmill.Parent = plot
	CollectionService:AddTag(plot, "Plot")
	plot.Parent = harness.serverRoot
	return treadmill
end

local function cartOf(owner: number, mode: string): Model
	local cart = Instance.new("Model")
	cart:SetAttribute("OwnerUserId", owner)
	cart:SetAttribute("Mode", mode)
	CollectionService:AddTag(cart, "Cart")
	cart.Parent = harness.serverRoot
	return cart
end

-- Lets `seconds` go by in frames, with what the engine does after each.
local function play(seconds: number)
	for _ = 1, math.ceil(seconds / 0.05) do
		harness.frame:Fire(0.05)
		RunService.PostSimulation:Wait()
	end
end

-- How far the joint `name` of `character` is from rest, in degrees.
local function turnOf(character: Model, name: string): number
	local _, angle = Avatars.joint(character, name).Transform:ToAxisAngle()
	return math.deg(math.abs(angle))
end

local function expectAtRest(character: Model)
	for _, joint in character:GetDescendants() do
		if joint:IsA("Motor6D") then
			expect(joint.Transform:FuzzyEq(CFrame.identity, 1e-3)).toBe(true)
		end
	end
end

-- How far the hands of `character` are from the handle of a cart.
local function missOf(character: Model): number
	local worst = 0
	for _, side in { "Left", "Right" } do
		local way = if side == "Left" then -1 else 1
		local target = Config.Pull.Handle * Vector3.new(way, 1, 1)
		local isR6 = character:FindFirstChild("Torso") ~= nil
		local hand = if isR6
			then Avatars.placeOf(character, `{side} Arm`) * Vector3.new(0, -1, 0)
			else Avatars.placeOf(character, `{side}Hand`).Position
		worst = math.max(worst, (hand - target).Magnitude)
	end
	return worst
end

describe("Poses of a runner", function()
	for _, rig in { "r15", "r6" } do
		itWhereTheEngineSteps(`has an avatar {rig} run on the treadmill, and stop`, function()
			local character = avatarOf(rig)
			local hip = if rig == "r6" then "Left Hip" else "LeftHip"
			local treadmill = treadmillOf(PLAYER)

			play(0.3)
			local most = 0
			for _ = 1, 12 do
				play(0.05)
				most = math.max(most, turnOf(character, hip))
			end
			expect(most).toBeGreaterThan(20)

			treadmill:SetAttribute("TrainingUserId", nil)
			play(0.4)
			expectAtRest(character)
		end)
	end
end)

describe("Poses of a runner who goes", function()
	itWhereTheEngineSteps("leaves nothing in the character of who stops", function()
		local character = Avatars.r15(harness, PLAYER)
		local before = #character:GetDescendants()
		local treadmill = treadmillOf(PLAYER)
		play(0.3)

		treadmill:SetAttribute("TrainingUserId", nil)
		play(0.4)

		expect(#character:GetDescendants()).toBe(before)
	end)

	itWhereTheEngineSteps("lets go of a runner who dies", function()
		local character = Avatars.r15(harness, PLAYER)
		treadmillOf(PLAYER)
		play(0.3)

		local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
		humanoid.Health = 0
		play(0.1)

		expectAtRest(character)
	end)

	itWhereTheEngineSteps("takes the next body of a runner whose character changes", function()
		Avatars.r15(harness, PLAYER)
		treadmillOf(PLAYER)
		play(0.3)

		harness.roots[PLAYER]:Destroy()
		local character = Avatars.r6(harness, PLAYER)
		play(0.6)

		expect(turnOf(character, "RootJoint")).toBeGreaterThan(2)
	end)
end)

describe("Poses of who pulls a cart", function()
	itWhereTheEngineSteps("puts both hands on the handle, with both kinds of avatar", function()
		for _, rig in { "r15", "r6" } do
			local character = avatarOf(rig)
			local cart = cartOf(PLAYER, "out")

			play(0.5)

			expect(missOf(character)).toBeLessThan(0.35)
			cart:Destroy()
			character:Destroy()
		end
	end)

	itWhereTheEngineSteps("lets go of the handle of a parked cart", function()
		local character = Avatars.r15(harness, PLAYER)
		local cart = cartOf(PLAYER, "out")
		play(0.5)

		cart:SetAttribute("Mode", "parked")
		play(0.4)

		expectAtRest(character)
	end)
end)
