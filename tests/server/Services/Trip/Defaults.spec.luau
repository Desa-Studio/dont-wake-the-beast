--!strict
-- Tests for Trip, empty arms: what the trip reports for a player who carries nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Where the player stands, far from every plot.
local MEADOW = Vector3.new(0, 3, -200)

local h: ServerHarness.Harness

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip with empty arms", function()
	it("reports no load, no sleep bars and every Calm charge", function()
		local _, session = ServerHarness.enter(h, 8000000001, MEADOW)
		local Trip = h.ctx.Trip

		expect(Trip.loadOf(session)).toEqual({ weight = 0, restless = false })
		expect(Trip.metersOf(session)).toEqual({})
		expect(Trip.calmChargesOf(session)).toBe(TripConfig.CalmCharges)
	end)
end)
