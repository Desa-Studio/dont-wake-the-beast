--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local FakeClock = require(script.Parent.FakeClock)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("FakeClock", function()
	it("starts at the given time", function()
		local clock = FakeClock.new(120)

		expect(clock:now()).toBe(120)
	end)

	it("advance moves now forward by the given seconds", function()
		local clock = FakeClock.new(10)

		clock:advance(2.5)

		expect(clock:now()).toBe(12.5)
	end)
end)
