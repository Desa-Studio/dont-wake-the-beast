--!strict
-- Tests for walking off the treadmill (R001-T121): who trains gets off by walking, on any device,
-- and neither a touch of the controls nor the walk that brought them there takes them off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local Config = require(ReplicatedStorage.Shared.Config.Treadmill)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
-- On the own treadmill of plot 1, the plot of the first player to enter.
local ON_TREADMILL = Vector3.new(-161, 3, 12)
local FRAME = 0.05

local h: ServerHarness.Harness
local player: Player
local session: Context.Session

local function humanoid(): Humanoid
	local character = assert(player.Character, "expected a character")
	return assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
end

-- The player pushes to walk with `strength`, from 0 to 1, for `seconds`, and goes on pushing.
local function push(strength: number, seconds: number)
	h.humanoidEvents:push(humanoid(), strength)
	for _ = 1, math.round(seconds / FRAME) do
		ServerHarness.step(h, FRAME)
	end
end

local function isTraining(): boolean
	return h.ctx.Treadmill.isTraining(session)
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	player, session = ServerHarness.enter(h, A, ON_TREADMILL)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Walking on the treadmill", function()
	it("gets off, credited, whoever starts to walk", function()
		ServerHarness.act(h, session, "TreadmillMount", {})
		push(0, 2)
		expect({ isTraining(), humanoid().WalkSpeed }).toEqual({ true, 0 })

		push(1, Config.WalkOffSeconds + 2 * FRAME)
		expect(isTraining()).toBe(false)
		expect(h.ctx.Treadmill.speedOf(session)).toBeGreaterThan(9.9)

		push(1, MovementConfig.CheckSeconds + FRAME)
		expect(humanoid().WalkSpeed >= MovementConfig.BaseWalkSpeed).toBe(true)
	end)

	it("keeps on it whoever touches the controls for a moment, however often", function()
		ServerHarness.act(h, session, "TreadmillMount", {})
		for _ = 1, 10 do
			push(0, FRAME)
			push(1, Config.WalkOffSeconds - FRAME)
		end

		expect(isTraining()).toBe(true)
	end)

	it("keeps on it whoever barely pushes the stick", function()
		ServerHarness.act(h, session, "TreadmillMount", {})
		push(0, FRAME)
		push(Config.WalkOffPush - 0.1, 5)

		expect(isTraining()).toBe(true)
	end)

	it("keeps on it whoever got on still walking, until they let go and walk", function()
		push(1, FRAME)
		ServerHarness.act(h, session, "TreadmillMount", {})
		push(1, 5)
		expect(isTraining()).toBe(true)

		push(0, FRAME)
		push(1, Config.WalkOffSeconds + 2 * FRAME)
		expect(isTraining()).toBe(false)
	end)
end)
