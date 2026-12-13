--!strict
-- Tests for TripControls: what the trip HUD reads and asks for.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	-- The controllers keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("TripControls before the server says anything", function()
	it("carries nothing, has no Calm going, does not sprint and helps nobody", function()
		local TripControls = ctx.TripControls

		expect(TripControls.cargo()).toEqual({})
		expect(TripControls.calmCharges()).toBe(0)
		expect(TripControls.calm()).toBeNil()
		expect(TripControls.sprinting()).toBe(false)
		expect(TripControls.helpTarget()).toBeNil()
	end)
end)
