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
local PoseSteps = require(ReplicatedStorage.Tests.client.Controllers.Poses.PoseSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local jest = JestGlobals.jest

local PLAYER, FAR_PLAYER = PoseSteps.Player, PoseSteps.Player + 1
local itWhereTheEngineSteps = PoseSteps.itWhereTheEngineSteps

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
	return PoseSteps.avatarOf(harness, PLAYER, rig)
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

local function play(seconds: number)
	PoseSteps.play(harness, seconds)
end

-- How far the joint `name` of a runner turns at most in a few steps, in degrees.
local function mostOf(character: Model, name: string): number
	local most = 0
	for _ = 1, 14 do
		play(0.05)
		most = math.max(most, PoseSteps.turnOf(character, name))
	end
	return most
end

describe("Poses of a runner", function()
	for _, rig in PoseSteps.Rigs do
		itWhereTheEngineSteps(`has an avatar {rig} run on the treadmill, and stop`, function()
			local character = avatarOf(rig)
			local hip = if rig == "r6" then "Left Hip" else "LeftHip"
			local treadmill = treadmillOf(PLAYER)

			play(0.3)
			expect(mostOf(character, hip)).toBeGreaterThan(20)

			treadmill:SetAttribute("TrainingUserId", nil)
			play(0.4)
			PoseSteps.expectAtRest(character)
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

		PoseSteps.expectAtRest(character)
	end)

	itWhereTheEngineSteps("takes the next body of a runner whose character changes", function()
		Avatars.r15(harness, PLAYER)
		treadmillOf(PLAYER)
		play(0.3)

		harness.roots[PLAYER]:Destroy()
		local character = Avatars.r6(harness, PLAYER)
		play(0.6)

		expect(PoseSteps.turnOf(character, "RootJoint")).toBeGreaterThan(2)
	end)
end)

describe("Poses of who pulls a cart", function()
	itWhereTheEngineSteps("puts both hands on the handle, with both kinds of avatar", function()
		for _, rig in PoseSteps.Rigs do
			local character = avatarOf(rig)
			local cart = cartOf(PLAYER, "out")

			play(0.5)

			expect(PoseSteps.missOf(character, Config.Pull.Handle)).toBeLessThan(0.35)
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

		PoseSteps.expectAtRest(character)
	end)
end)

describe("Poses of a runner nobody looked at", function()
	itWhereTheEngineSteps("is as tired when the camera comes back", function()
		local character = Avatars.r15(harness, PLAYER)
		treadmillOf(PLAYER)
		local root = harness.roots[PLAYER]
		root.CFrame += Vector3.new(0, 0, Config.MaxDistance + 50)
		for _ = 1, Config.Tired.Full do
			harness.frame:Fire(1)
		end
		expect(PoseSteps.turnOf(character, "LeftHip")).toBeLessThan(1)

		root.CFrame -= Vector3.new(0, 0, Config.MaxDistance + 50)
		play(0.6)

		-- Upright, the elbows of a runner are bent by about 90 degrees; tired, they hang.
		expect(PoseSteps.turnOf(character, "LeftElbow")).toBeLessThan(65)
	end)
end)

describe("Poses of an avatar that changes while it runs", function()
	itWhereTheEngineSteps("reaches the handle with another size", function()
		local character = Avatars.r15(harness, PLAYER)
		cartOf(PLAYER, "out")
		play(0.5)

		-- As the engine does with the look of another avatar: the joints are the same, elsewhere.
		Avatars.joint(character, "Waist").C0 *= CFrame.new(0, -0.6, 0)
		play(0.8)

		expect(PoseSteps.missOf(character, Config.Pull.Handle)).toBeLessThan(0.35)
	end)

	itWhereTheEngineSteps("waits for a body that is still coming in, and takes it then", function()
		local character = Avatars.r15(harness, PLAYER)
		local knee = Avatars.joint(character, "LeftKnee")
		local shin = knee.Parent
		knee.Parent = nil
		treadmillOf(PLAYER)
		play(0.4)
		PoseSteps.expectAtRest(character)

		knee.Parent = shin
		play(0.6)

		expect(PoseSteps.turnOf(character, "LeftElbow")).toBeGreaterThan(40)
	end)
end)

describe("Poses between two states", function()
	itWhereTheEngineSteps("fades out of a body that no animation moves", function()
		local character = Avatars.r15(harness, PLAYER)
		local cart = cartOf(PLAYER, "out")
		play(0.6)
		local whole = PoseSteps.turnOf(character, "LeftShoulder")

		cart:SetAttribute("Mode", "parked")
		harness.frame:Fire(Config.BlendOut * 0.6)
		RunService.PostSimulation:Wait()

		local left = PoseSteps.turnOf(character, "LeftShoulder")
		expect(left).toBeGreaterThan(whole * 0.2)
		expect(left).toBeLessThan(whole * 0.6)
	end)

	itWhereTheEngineSteps("puts the pose back in a step that no frame came before", function()
		local character = Avatars.r15(harness, PLAYER)
		treadmillOf(PLAYER)
		play(0.6)
		local elbow = PoseSteps.turnOf(character, "LeftElbow")

		PoseSteps.stepAlone(character, "LeftElbow", 3)

		expect(elbow).toBeGreaterThan(40)
		expect(PoseSteps.turnOf(character, "LeftElbow")).toBeCloseTo(elbow, 1)
	end)
end)

describe("Poses of a runner far away", function()
	itWhereTheEngineSteps("moves half as often, at the same pace", function()
		local near, far = Avatars.r15(harness, PLAYER), Avatars.r15(harness, FAR_PLAYER)
		treadmillOf(PLAYER)
		treadmillOf(FAR_PLAYER)
		harness.roots[FAR_PLAYER].CFrame += Vector3.new(0, 0, Config.FarDistance + 20)
		play(0.6)

		local moves = { [near] = 0, [far] = 0 }
		for _ = 1, 20 do
			local before = {}
			for character in moves do
				before[character] = Avatars.joint(character, "LeftHip").Transform
			end
			harness.frame:Fire(Config.FarSeconds * 0.6)
			RunService.PostSimulation:Wait()
			for character, transform in before do
				local now = Avatars.joint(character, "LeftHip").Transform
				moves[character] += if now:FuzzyEq(transform, 1e-4) then 0 else 1
			end
		end

		expect(moves[near]).toBeGreaterThan(15)
		expect(moves[far]).toBeLessThanOrEqual(10)
		local pace = PoseSteps.turnOf(near, "LeftHip")
		expect(PoseSteps.turnOf(far, "LeftHip")).toBeCloseTo(pace, 0)
	end)
end)

describe("Poses of who arrives late", function()
	itWhereTheEngineSteps("shows a runner who was there before this client", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		treadmillOf(PLAYER)
		local character = Avatars.r6(harness, PLAYER)

		ClientHarness.boot(harness)
		play(0.5)

		expect(mostOf(character, "Left Hip")).toBeGreaterThan(20)
	end)
end)
