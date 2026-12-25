--!strict
-- Tests for BedView when the player comes back and their beast woke up meanwhile: it waits in the bed to be seen
-- and is never in the pen too (spec 010, P).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local BedScene = require(ReplicatedStorage.Tests.client.BedScene)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN = PenHarness.Own
-- The beast that woke up, and the pen it is in.
local WOKE = { species = "meadow_common", size = "Large", number = 1 }
local PEN: { PenHarness.Beast } =
	{ { species = "meadow_rare" }, { species = "meadow_common", size = "Large" } }

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("BedView waiting", function()
	it("has the one that woke up while the player was away wait until they look", function()
		local isLooking = false
		harness.toScreen = function(): Vector2?
			return if isLooking then Vector2.zero else nil
		end
		local model = BedScene.plot(harness, 1, OWN)
		BedScene.push(harness, { woke = WOKE, pen = PEN })
		PenHarness.show(model, 1, PEN)
		ClientHarness.check(harness)
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Up)
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(1)

		-- From the gate it does not count: the treadmill may stand before the bed.
		isLooking = true
		harness.here = BedRules.place(1).Position + Vector3.new(0, 8, -55)
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Up)
		PenHarness.cameraNear(harness, 1, 20)
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.GrewBig)
		BedScene.frames(harness, Bed.Morning.Seconds + 0.5)
		expect(BedScene.drawingOf(harness, 1)).toBeNil()
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(2)

		-- Told once.
		ClientHarness.check(harness)
		expect(BedScene.signOf(harness, 1)).toBe(Copy.Dreams.Empty)
	end)
end)
