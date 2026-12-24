--!strict
-- Tests for TreadmillView with treadmills of blocks, as a level without a model is drawn: the belt of each
-- one near the camera moves while somebody trains on it. The runner is not its business:
-- Controllers/Poses moves them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local TreadmillScene =
	require(ReplicatedStorage.Tests.client.Controllers.TreadmillView.TreadmillScene)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local RUNNER = TreadmillScene.RUNNER
local NEAR = Vector3.new(0, 0, 10)
-- The run animation of the default R15 Animate.
local RUN_ANIMATION = "rbxassetid://913376220"
-- One short frame.
local FRAME = 0.1

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A character as the engine makes it for `userId`: a root, a Humanoid with its Animator and the
-- default Animate with its run animation. Returns the Animator and the run animation.
local function runnerCharacter(userId: number): (Animator, Animation)
	local character = Instance.new("Model")
	character.Name = `Character{userId}`
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Parent = character
	local humanoid = Instance.new("Humanoid")
	local animator = Instance.new("Animator")
	animator.Parent = humanoid
	humanoid.Parent = character
	local animate = Instance.new("LocalScript")
	animate.Name = "Animate"
	local run = Instance.new("StringValue")
	run.Name = "run"
	local runAnim = Instance.new("Animation")
	runAnim.Name = "RunAnim"
	runAnim.AnimationId = RUN_ANIMATION
	runAnim.Parent = run
	run.Parent = animate
	animate.Parent = character
	character.Parent = harness.serverRoot
	harness.roots[userId] = root
	return animator, runAnim
end

-- The track of `animation` that `animator` plays now, if any.
local function playing(animator: Animator, animation: Animation): AnimationTrack?
	for _, track in animator:GetPlayingAnimationTracks() do
		if track.Animation == animation then
			return track
		end
	end
	return nil
end

describe("TreadmillView belt", function()
	it("moves the belt of a treadmill with a runner and leaves the others", function()
		TreadmillScene.plot(harness, 1, NEAR, RUNNER)
		TreadmillScene.plot(harness, 2, Vector3.new(20, 0, 10), nil)
		ClientHarness.check(harness)
		local running, still = TreadmillScene.marks(harness, 1), TreadmillScene.marks(harness, 2)
		expect(#running > 0).toBe(true)
		expect(#still).toBe(#running)

		harness.frame:Fire(FRAME)

		local moved = TreadmillScene.marks(harness, 1)
		for at, z in running do
			-- Under the runner, who faces the plaza (-z), the belt runs back, towards +z; a mark
			-- that runs off the back of the belt comes round to its front.
			local length = Looks.Body.BeltSize.Z
			expect((moved[at] - z) % length).toBeCloseTo(Looks.BeltSpeed * FRAME, 3)
		end
		expect(TreadmillScene.marks(harness, 2)).toEqual(still)
	end)

	it("starts and stops the belt in the frame its runner gets on or off", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil)
		ClientHarness.check(harness)
		local still = TreadmillScene.marks(harness, 1)
		local treadmill = TreadmillScene.treadmillOf(plot)

		treadmill:SetAttribute("TrainingUserId", RUNNER)
		task.wait()
		harness.frame:Fire(1 / 60)
		local moved = TreadmillScene.marks(harness, 1)
		expect(moved).never.toEqual(still)

		treadmill:SetAttribute("TrainingUserId", nil)
		task.wait()
		harness.frame:Fire(1 / 60)
		expect(TreadmillScene.marks(harness, 1)).toEqual(moved)
	end)
end)

describe("TreadmillView runner", function()
	it("leaves the character of the runner to the poses", function()
		local animator, runAnim = runnerCharacter(RUNNER)
		TreadmillScene.plot(harness, 1, NEAR, RUNNER)

		ClientHarness.check(harness)

		expect(playing(animator, runAnim)).toBeNil()
	end)
end)

describe("TreadmillView blocks", function()
	it("draws a level without a model in its look, and nothing of it is solid", function()
		for index = 1, #Looks.Levels + 1 do
			TreadmillScene.plot(harness, index, NEAR, nil, index - 1)
		end
		ClientHarness.check(harness)

		for index = 1, #Looks.Levels + 1 do
			-- Above the last level, the look of the last.
			local look = Looks.Levels[math.min(index, #Looks.Levels)]
			local view = assert(TreadmillScene.drawn(harness, index), "expected the drawing")
			local stripes = 0
			for _, item in view:GetChildren() do
				assert(item:IsA("BasePart"), "expected only parts")
				expect({ item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch }).toEqual({
					true,
					false,
					false,
					false,
				})
				stripes += if item.Name == "Stripe" then 1 else 0
			end
			expect(stripes).toBe(look.Stripes)
			expect(TreadmillScene.part(harness, index, "Frame").Color == look.Frame).toBe(true)
			expect(TreadmillScene.part(harness, index, "Bar").Color == look.Accent).toBe(true)
			local rail = TreadmillScene.part(harness, index, "Rail")
			expect(rail.Size.Y).toBeCloseTo(look.RailHeight, 3)
		end
	end)
end)

describe("TreadmillView drawing", function()
	it("hides the server's body under the drawing and shows it again without one", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil)
		local treadmill = TreadmillScene.treadmillOf(plot)
		ClientHarness.check(harness)
		for _, part in treadmill:GetChildren() do
			expect((part :: BasePart).LocalTransparencyModifier).toBe(1)
		end

		harness.here += Vector3.new(1000, 0, 0)
		ClientHarness.check(harness)

		for _, part in treadmill:GetChildren() do
			expect((part :: BasePart).LocalTransparencyModifier).toBe(0)
		end
	end)

	it("draws the new level when it changes", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil, 2)
		ClientHarness.check(harness)

		TreadmillScene.treadmillOf(plot):SetAttribute("Level", 3)
		ClientHarness.check(harness)

		local frame = TreadmillScene.part(harness, 1, "Frame")
		expect(frame.Color == Looks.Levels[4].Frame).toBe(true)
	end)
end)

describe("TreadmillView streaming", function()
	it("hides a part of the server's body that comes after the drawing", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil)
		local treadmill = TreadmillScene.treadmillOf(plot)
		local belt = assert(treadmill:FindFirstChild("Belt"), "expected the belt")
		belt.Parent = nil
		ClientHarness.check(harness)

		belt.Parent = treadmill
		ClientHarness.check(harness)

		expect((belt :: BasePart).LocalTransparencyModifier).toBe(1)
	end)

	it("follows the runner of a treadmill that streamed out and in again", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, nil)
		ClientHarness.check(harness)
		TreadmillScene.treadmillOf(plot):Destroy()
		ClientHarness.check(harness)
		expect(TreadmillScene.drawn(harness, 1)).toBeNil()

		local other = TreadmillScene.plot(harness, 2, NEAR, RUNNER)
		TreadmillScene.treadmillOf(other).Parent = plot
		ClientHarness.check(harness)
		local before = TreadmillScene.marks(harness, 1)
		harness.frame:Fire(FRAME)

		expect(TreadmillScene.marks(harness, 1)).never.toEqual(before)
	end)
end)

describe("TreadmillView teardown", function()
	it("drops the drawing when the plot goes away", function()
		local plot = TreadmillScene.plot(harness, 1, NEAR, RUNNER)
		ClientHarness.check(harness)
		expect(TreadmillScene.drawn(harness, 1)).never.toBeNil()

		plot:Destroy()
		task.wait()

		expect(TreadmillScene.drawn(harness, 1)).toBeNil()
	end)

	it("drops a treadmill that leaves the camera's reach", function()
		TreadmillScene.plot(harness, 1, NEAR, RUNNER)
		ClientHarness.check(harness)
		expect(TreadmillScene.drawn(harness, 1)).never.toBeNil()

		harness.here += Vector3.new(1000, 0, 0)
		ClientHarness.check(harness)

		expect(TreadmillScene.drawn(harness, 1)).toBeNil()
	end)
end)
