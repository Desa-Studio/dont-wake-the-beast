--!strict
-- Tests for Log: counters that tests and analytics can read back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Log = require(ReplicatedStorage.Shared.Infra.Log)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("Log", function()
	it("counter is 0 for a key that was never counted", function()
		expect(Log.counter("LogSpec", "never")).toBe(0)
	end)

	it("count adds one to the counter of its scope and key", function()
		Log.count("LogSpec", "twice")
		Log.count("LogSpec", "twice")

		expect(Log.counter("LogSpec", "twice")).toBe(2)
	end)

	it("keeps the same key apart in two scopes", function()
		Log.count("LogSpecA", "shared")

		expect(Log.counter("LogSpecA", "shared")).toBe(1)
		expect(Log.counter("LogSpecB", "shared")).toBe(0)
	end)
end)
