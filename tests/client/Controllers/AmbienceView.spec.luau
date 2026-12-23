--!strict
-- Tests for AmbienceView: the light changes with the stage, only here, and always gets to its end
-- (spec 003, T032).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Ambience = require(ReplicatedStorage.Shared.Config.Ambience)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BRIGHTNESS = 2.1
local harness: ClientHarness.Harness
local air: Atmosphere
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	Lighting:ClearAllChildren()
	Lighting.Brightness = BRIGHTNESS
	Lighting.GlobalShadows = true
	air = Instance.new("Atmosphere")
	air.Haze = 0.6
	air.Parent = Lighting
	harness = ClientHarness.new()
	harness.lighting = Lighting
	harness.ownPosition = Vector3.new(0, 3, 0)
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
	Lighting:ClearAllChildren()
end)

local function inside(biome: string): Vector3
	return Vector3.new(0, 3, -(WorldLayout.biome(biome).start + 20))
end

local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 20) do
		harness.frame:Fire(0.05)
	end
end

describe("AmbienceView", function()
	it("leaves the light of the place alone in the base", function()
		wait(3)
		expect(Lighting.Brightness).toBeCloseTo(BRIGHTNESS, 5)
		expect(air.Haze).toBeCloseTo(0.6, 5)
	end)

	it("turns to the light of a stage in its seconds, little by little", function()
		local swamp = Ambience.Stages.Swamp
		harness.ownPosition = inside("Swamp")
		wait(1.2)
		expect(Lighting.Brightness < BRIGHTNESS).toBe(true)
		expect(Lighting.Brightness > swamp.Brightness).toBe(true)

		wait(Ambience.Seconds)
		expect(Lighting.Brightness).toBeCloseTo(swamp.Brightness, 5)
		expect(air.Haze).toBeCloseTo(swamp.Haze, 5)
		expect((Lighting:FindFirstChildOfClass("Sky") :: Sky).SkyboxUp).toBe(swamp.Sky.Up)
	end)

	it("comes back whole from a stage left at once", function()
		harness.ownPosition = inside("Swamp")
		wait(0.8)
		harness.ownPosition = Vector3.new(0, 3, 0)
		wait(Ambience.Seconds + 0.5)
		expect(Lighting.Brightness).toBeCloseTo(BRIGHTNESS, 5)
		expect(air.Haze).toBeCloseTo(0.6, 5)
	end)

	it("keeps the light it has while there is no character", function()
		harness.ownPosition = inside("Swamp")
		wait(Ambience.Seconds + 0.5)
		harness.ownPosition = nil
		wait(3)
		expect(Lighting.Brightness).toBeCloseTo(Ambience.Stages.Swamp.Brightness, 5)
	end)
end)

describe("AmbienceView and the detail", function()
	it("has no shadows with the effects at their lowest, and has them again after", function()
		ctx.AmbienceView.setDetail("Low")
		expect(Lighting.GlobalShadows).toBe(false)
		ctx.AmbienceView.setDetail("High")
		expect(Lighting.GlobalShadows).toBe(true)
	end)

	it("has no shadows from the start on a slow device", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.lighting = Lighting
		harness.savedQuality = 1
		ctx = ClientHarness.boot(harness)

		expect(ctx.SettingsControls.detail()).toBe("Low")
		expect(Lighting.GlobalShadows).toBe(false)
	end)
end)
