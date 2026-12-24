--!strict
-- Tests for TreadmillView with the player beside a treadmill: the beast turns to glass while it stands
-- between the camera and them, and only then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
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

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.treadmillModels = { [LEVEL] = FakeTreadmill }
	ClientHarness.boot(harness)
	middle = (harness.here + SPOT) * Vector3.new(1, 0, 1)
	TreadmillScene.plot(harness, 1, SPOT, nil, LEVEL)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- How see-through the beast is once the camera has been at `eye` and the player at `player` for a while,
-- both from the middle of the treadmill.
local function glassFrom(eye: Vector3, player: Vector3): number
	harness.here, harness.ownPosition = middle + eye, middle + player
	for _ = 1, 4 do
		ClientHarness.check(harness)
	end
	return TreadmillScene.part(harness, 1, "Body").LocalTransparencyModifier
end

describe("TreadmillView sight", function()
	it("turns the beast to glass for a player behind it, and back", function()
		expect(glassFrom(Vector3.new(0, 7, 3), Vector3.new(0, 3, -9.5))).toBeCloseTo(Looks.Glass, 3)
		expect(glassFrom(Vector3.new(0, 7, -22), Vector3.new(0, 3, -9.5))).toBe(0)
	end)

	it("keeps it whole for its runner, seen from behind, and for who walks by", function()
		expect(glassFrom(Vector3.new(0, 8, 21), Vector3.new(0, 3, 0.5))).toBe(0)
		expect(glassFrom(Vector3.new(9, 7, 12), Vector3.new(9, 3, -2))).toBe(0)
	end)
end)
