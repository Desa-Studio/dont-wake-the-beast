--!strict
-- Tests for TreadmillView: the belt of each treadmill near the camera moves while somebody trains
-- on it, and the runner plays the run animation of their own Animate (conflict C12).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Two other players of the server, who train.
local RUNNER, NEXT_RUNNER = 8000000002, 8000000003
-- The belt of the server's treadmill: its size and how high its middle is.
local BELT_SIZE = Vector3.new(4.4, 0.2, 9)
local BELT_HEIGHT = 0.7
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

-- A plot as the server shows it: a model tagged `Plot` with its treadmill and the treadmill's
-- belt, `offset` studs from the camera, with `runner` training on it when given.
local function plotWith(index: number, offset: Vector3, runner: number?): Model
	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("PlotIndex", index)
	local treadmill = Instance.new("Model")
	treadmill.Name = "Treadmill"
	treadmill:SetAttribute("Level", 0)
	treadmill:SetAttribute("TrainingUserId", runner)
	local belt = Instance.new("Part")
	belt.Name = "Belt"
	belt.Anchored = true
	belt.Size = BELT_SIZE
	local at = harness.here + offset
	belt.CFrame = CFrame.new(at.X, BELT_HEIGHT, at.Z)
	belt.Parent = treadmill
	treadmill.Parent = model
	CollectionService:AddTag(model, "Plot")
	model.Parent = harness.serverRoot
	return model
end

-- The marks drawn on the belt of plot `index`, in order.
local function marksOf(index: number): { BasePart }
	local views = harness.viewRoot:FindFirstChild("TreadmillViews")
	local view = if views then views:FindFirstChild(`Plot{index}`) else nil
	local found: { BasePart } = {}
	for at = 1, if view then #view:GetChildren() else 0 do
		local mark = (view :: Instance):FindFirstChild(`Mark{at}`)
		assert(mark and mark:IsA("BasePart"), `expected Mark{at}`)
		table.insert(found, mark)
	end
	return found
end

local function zOf(marks: { BasePart }): { number }
	local list = {}
	for _, mark in marks do
		table.insert(list, mark.Position.Z)
	end
	return list
end

-- A character as the engine makes it for `userId`: a root, a Humanoid with its Animator and the
-- default Animate with its run animation, unless `withoutAnimate`. Returns the Animator and the
-- run animation.
local function runnerCharacter(userId: number, withoutAnimate: boolean?): (Animator, Animation)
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
	animate.Parent = if withoutAnimate then nil else character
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
		plotWith(1, Vector3.new(0, 0, 10), RUNNER)
		plotWith(2, Vector3.new(20, 0, 10), nil)
		ClientHarness.check(harness)
		local running, still = zOf(marksOf(1)), zOf(marksOf(2))
		expect(#running > 0).toBe(true)
		expect(#still).toBe(#running)

		harness.frame:Fire(FRAME)

		local moved = zOf(marksOf(1))
		for at, z in running do
			-- Under the runner, who faces the plaza (-z), the belt runs back, towards +z; a mark
			-- that runs off the back of the belt comes round to its front.
			expect((moved[at] - z) % BELT_SIZE.Z).toBeCloseTo(Looks.BeltSpeed * FRAME, 3)
		end
		expect(zOf(marksOf(2))).toEqual(still)
	end)

	it("starts and stops the belt in the frame its runner gets on or off", function()
		local plot = plotWith(1, Vector3.new(0, 0, 10), nil)
		ClientHarness.check(harness)
		local still = zOf(marksOf(1))
		local treadmill = assert(plot:FindFirstChild("Treadmill"), "expected the treadmill")

		treadmill:SetAttribute("TrainingUserId", RUNNER)
		task.wait()
		harness.frame:Fire(1 / 60)
		local moved = zOf(marksOf(1))
		expect(moved).never.toEqual(still)

		treadmill:SetAttribute("TrainingUserId", nil)
		task.wait()
		harness.frame:Fire(1 / 60)
		expect(zOf(marksOf(1))).toEqual(moved)
	end)
end)

describe("TreadmillView runner", function()
	it("plays the runner's own run animation and stops it when they step off", function()
		local animator, runAnim = runnerCharacter(RUNNER)
		local plot = plotWith(1, Vector3.new(0, 0, 10), RUNNER)

		ClientHarness.check(harness)

		local track = playing(animator, runAnim)
		assert(track, "expected the run animation to play")
		expect(track.Looped).toBe(true)
		expect(track.Priority).toBe(Enum.AnimationPriority.Action)

		local treadmill = assert(plot:FindFirstChild("Treadmill"), "expected the treadmill")
		treadmill:SetAttribute("TrainingUserId", nil)
		ClientHarness.check(harness)

		expect(track.IsPlaying).toBe(false)
	end)
end)

describe("TreadmillView runners", function()
	it("plays the run of the new runner when somebody else gets on", function()
		local firstAnimator, firstRun = runnerCharacter(RUNNER)
		local nextAnimator, nextRun = runnerCharacter(NEXT_RUNNER)
		local plot = plotWith(1, Vector3.new(0, 0, 10), RUNNER)
		ClientHarness.check(harness)
		local first = assert(playing(firstAnimator, firstRun), "expected the first runner to run")

		local treadmill = assert(plot:FindFirstChild("Treadmill"), "expected the treadmill")
		treadmill:SetAttribute("TrainingUserId", NEXT_RUNNER)
		ClientHarness.check(harness)

		expect(first.IsPlaying).toBe(false)
		expect(playing(nextAnimator, nextRun)).never.toBeNil()
	end)

	it("moves the belt of a runner whose character has no Animate", function()
		runnerCharacter(RUNNER, true)
		plotWith(1, Vector3.new(0, 0, 10), RUNNER)
		ClientHarness.check(harness)
		local before = zOf(marksOf(1))

		harness.frame:Fire(FRAME)

		expect(zOf(marksOf(1))).never.toEqual(before)
	end)
end)

describe("TreadmillView teardown", function()
	it("drops the marks and stops the run when the plot goes away", function()
		local animator, runAnim = runnerCharacter(RUNNER)
		local plot = plotWith(1, Vector3.new(0, 0, 10), RUNNER)
		ClientHarness.check(harness)
		local track = assert(playing(animator, runAnim), "expected the run animation to play")

		plot:Destroy()
		task.wait()

		expect(#marksOf(1)).toBe(0)
		expect(track.IsPlaying).toBe(false)
	end)

	it("drops a treadmill that leaves the camera's reach", function()
		local animator, runAnim = runnerCharacter(RUNNER)
		plotWith(1, Vector3.new(0, 0, 10), RUNNER)
		ClientHarness.check(harness)
		local track = assert(playing(animator, runAnim), "expected the run animation to play")

		harness.here += Vector3.new(1000, 0, 0)
		ClientHarness.check(harness)

		expect(#marksOf(1)).toBe(0)
		expect(track.IsPlaying).toBe(false)
	end)
end)
