--!strict
-- Tests for HumanoidEvents: the engine's jumps and deaths reach whoever listens. They need the
-- engine to step a Humanoid's states, which hidden Studio (the local gate) does and the cloud
-- place of the CI does not, so they run only in Studio; everywhere else the services are tested
-- with tests/fakes/FakeHumanoidEvents.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HumanoidEvents = require(ReplicatedStorage.Shared.Infra.HumanoidEvents)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The engine reports a state on a later frame, one or several under load.
local WAIT_SECONDS = 2
-- High enough that a body falling for WAIT_SECONDS stays far above the floor of the place.
local START_HEIGHT = 1000

-- Only where the engine steps humanoids; see the top of the file.
local itWhereHumanoidsStep = if RunService:IsStudio() then it else it.skip

local root: Folder

-- A character in the Workspace with a Humanoid and a root free to move: an anchored root never
-- changes state. It starts high above any floor, so it does not land while a test waits and only
-- a jump can satisfy the jump test.
local function newHumanoid(): Humanoid
	local character = Instance.new("Model")
	local part = Instance.new("Part")
	part.Name = "HumanoidRootPart"
	part.Size = Vector3.new(2, 2, 1)
	part.Position = Vector3.new(0, START_HEIGHT, 0)
	part.Parent = character
	character.PrimaryPart = part
	local humanoid = Instance.new("Humanoid")
	humanoid.Parent = character
	character.Parent = root
	task.wait()
	return humanoid
end

-- Waits until `done` says so or WAIT_SECONDS pass, and returns what it said last.
local function waitFor(done: () -> boolean): boolean
	local deadline = os.clock() + WAIT_SECONDS
	while not done() and os.clock() < deadline do
		task.wait()
	end
	return done()
end

beforeEach(function()
	root = Instance.new("Folder")
	root.Parent = Workspace
end)

afterEach(function()
	root:Destroy()
end)

describe("HumanoidEvents", function()
	itWhereHumanoidsStep("reports a jump when the Humanoid enters the Jumping state", function()
		local humanoid = newHumanoid()
		local jumps = 0
		local stop = HumanoidEvents.onJumped(humanoid, function()
			jumps += 1
		end)

		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)

		expect(waitFor(function()
			return jumps > 0
		end)).toBe(true)
		stop()
	end)

	itWhereHumanoidsStep("reports a death when the Humanoid dies", function()
		local humanoid = newHumanoid()
		local deaths = 0
		local stop = HumanoidEvents.onDied(humanoid, function()
			deaths += 1
		end)

		humanoid.Health = 0
		humanoid:ChangeState(Enum.HumanoidStateType.Dead)

		expect(waitFor(function()
			return deaths > 0
		end)).toBe(true)
		stop()
	end)

	itWhereHumanoidsStep("says how hard a Humanoid is told to walk", function()
		local humanoid = newHumanoid()
		expect(HumanoidEvents.pushOf(humanoid)).toBe(0)

		humanoid:Move(Vector3.new(0.6, 0, 0))

		expect(waitFor(function()
			return math.abs(HumanoidEvents.pushOf(humanoid) - 0.6) < 0.01
		end)).toBe(true)
	end)
end)
