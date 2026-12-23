--!strict
-- Tests for MapPieceView/Reach: only what the player can make out is in the world, and it all comes back
-- as they go (spec 003, T034).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness

local function frames(count: number)
	for _ = 1, count do
		ClientHarness.advance(harness, 1 / 60)
	end
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	harness.ownPosition = Vector3.new(0, 3, 0)
	ClientHarness.boot(harness)
	task.wait()
	frames(400)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function isThere(name: string): boolean
	return (harness.viewRoot:FindFirstChild("LandmarkViews") :: Folder):FindFirstChild(name) ~= nil
end

describe("MapPieceView reach", function()
	it("draws from the base the base and Meadow, and nothing beyond", function()
		expect(isThere("Tortoise")).toBe(true)
		expect(isThere("Bull")).toBe(true)
		expect(isThere("CrocodileHead")).toBe(false)
		expect(isThere("Salamander")).toBe(false)
	end)

	it("brings the pieces back as the player goes on, and takes the ones behind", function()
		harness.ownPosition = Vector3.new(0, 3, -(WorldLayout.biome("Volcano").start + 50))
		frames(400)
		expect(isThere("Salamander")).toBe(true)
		expect(isThere("PolarBear")).toBe(true)
		expect(isThere("Tortoise")).toBe(false)

		harness.ownPosition = Vector3.new(0, 3, 0)
		frames(400)
		expect(isThere("Tortoise")).toBe(true)
		expect(isThere("Salamander")).toBe(false)
	end)
end)
