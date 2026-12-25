--!strict
-- Tests for PlotView when things come out of turn: meshes that are late, a rebirth on top of another and an
-- owner who leaves in the middle (spec 007, P1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PlotScene = require(ReplicatedStorage.Tests.client.Controllers.PlotView.PlotScene)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN, OTHER = PlotScene.Own, PlotScene.Other

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = PlotScene.new()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function boot()
	ctx = PlotScene.boot(harness)
end

describe("PlotView and the meshes", function()
	it("puts up what came and adds the rest when it comes", function()
		local bring = PlotScene.holdBack(harness, "PenCrystalSlope")
		PlotScene.plot(harness, 1, OTHER, 6)
		boot()
		ClientHarness.advance(harness, 11)
		PlotScene.frames(harness, 0.5)
		expect(PlotScene.lookOn(harness, 1):FindFirstChild("PenCrystalSlopeBody")).toBeNil()
		expect(PlotScene.lookOn(harness, 1):FindFirstChild("PenCrystalGateBody") ~= nil).toBe(true)

		bring()
		PlotScene.frames(harness, 0.5)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look5" })
		expect(PlotScene.lookOn(harness, 1):FindFirstChild("PenCrystalSlopeBody") ~= nil).toBe(true)
	end)
end)

describe("PlotView and what comes in the middle", function()
	it("puts up the piece it promises once its mesh comes", function()
		local bring = PlotScene.holdBack(harness, "IceCrystals")
		PlotScene.plot(harness, 1, OWN, 4)
		boot()
		ClientHarness.advance(harness, 11)
		PlotScene.frames(harness, 0.5)
		expect(
			assert(PlotScene.token(harness), "expected a token"):FindFirstChild("IceCrystalsBody")
		).toBeNil()

		bring()
		PlotScene.frames(harness, 0.5)
		expect(
			assert(PlotScene.token(harness), "expected a token"):FindFirstChild("IceCrystalsBody")
				~= nil
		).toBe(true)
	end)

	it("still waits for the scene when a mesh comes meanwhile", function()
		local bring = PlotScene.holdBack(harness, "PenCrystalSlope")
		local plot = PlotScene.plot(harness, 1, OWN, 6)
		boot()
		ClientHarness.advance(harness, 11)
		PlotScene.frames(harness, 0.5)

		plot:SetAttribute("Rebirths", 7)
		PlotScene.frames(harness, 0.2)
		bring()
		PlotScene.frames(harness, 0.5)
		ctx.PlotView.grow()
		PlotScene.frames(harness, 0.3)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look5", "Look5" })
	end)

	it("ends what it was building when another rebirth comes", function()
		local plot = PlotScene.plot(harness, 1, OWN, 1)
		boot()
		PlotScene.frames(harness, 0.5)
		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, 0.1)
		ctx.PlotView.grow()
		PlotScene.frames(harness, 0.3)

		plot:SetAttribute("Rebirths", 3)
		PlotScene.frames(harness, PlotLooks.GrowSeconds)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look3" })
	end)
end)

describe("PlotView when somebody leaves in the middle", function()
	it("clears a pen whose owner leaves while it is built", function()
		local plot = PlotScene.plot(harness, 1, OTHER, 1)
		boot()
		PlotScene.frames(harness, 0.5)
		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, 0.3)

		plot:SetAttribute("OwnerUserId", nil)
		plot:SetAttribute("Rebirths", nil)
		PlotScene.frames(harness, PlotLooks.GrowSeconds + 0.1)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look1" })
	end)

	it("changes at once for who asked Roblox for less motion", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		local plot = PlotScene.plot(harness, 1, OTHER, 1)
		boot()
		PlotScene.frames(harness, 0.5)
		plot:SetAttribute("Rebirths", 2)
		PlotScene.frames(harness, 0.1)
		expect(PlotScene.looksOn(harness, 1)).toEqual({ "Look3" })
	end)
end)
