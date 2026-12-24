--!strict
-- Tests for TreadmillView with the player beside a treadmill: the beast goes out of sight while it stands
-- between the camera and them, and only then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local TreadmillScene =
	require(ReplicatedStorage.Tests.client.Controllers.TreadmillView.TreadmillScene)
local FakeTreadmill = require(ReplicatedStorage.Tests.fakes.FakeTreadmill)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local LEVEL = 3
-- Where the middle of the treadmill is from the camera of the harness, which every test moves.
local SPOT = Vector3.new(0, 0, -20)

local harness: ClientHarness.Harness
local middle: Vector3
local plot: Model

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.treadmillModels = { [LEVEL] = FakeTreadmill }
	ClientHarness.boot(harness)
	middle = (harness.here + SPOT) * Vector3.new(1, 0, 1)
	plot = TreadmillScene.plot(harness, 1, SPOT, nil, LEVEL)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- How see-through every part of the beast is, at least, once the camera has been at `eye` and the player at `player` for a while,
-- both from the middle of the treadmill.
local function glassFrom(eye: Vector3, player: Vector3): number
	harness.here, harness.ownPosition = middle + eye, middle + player
	for _ = 1, 4 do
		ClientHarness.check(harness)
	end
	local view = assert(TreadmillScene.drawn(harness, 1), "expected the drawing")
	local least = 1
	for _, part in view:GetChildren() do
		if part:IsA("BasePart") then
			least = math.min(least, part.LocalTransparencyModifier)
		end
	end
	return least
end

describe("TreadmillView sight", function()
	it("leaves no veil of the beast before a player behind it, and brings it back", function()
		expect(glassFrom(Vector3.new(0, 7, 3), Vector3.new(0, 3, -9.5))).toBe(1)
		expect(glassFrom(Vector3.new(0, 7, -22), Vector3.new(0, 3, -9.5))).toBe(0)
	end)

	it("does the same with one of blocks, as the first the player sees", function()
		TreadmillScene.treadmillOf(plot):SetAttribute("Level", LEVEL + 1)
		expect(glassFrom(Vector3.new(0, 4, 3), Vector3.new(0, 3, -9.5))).toBe(1)
	end)

	it("keeps it whole for its runner, seen from behind, and for who walks by", function()
		expect(glassFrom(Vector3.new(0, 8, 21), Vector3.new(0, 3, 0.5))).toBe(0)
		expect(glassFrom(Vector3.new(9, 7, 12), Vector3.new(9, 3, -2))).toBe(0)
	end)
end)
