--!strict
-- Tests for Failure: what a step raised, with its traceback, or nil when it ran clean.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Failure = require(ReplicatedStorage.Shared.Infra.Failure)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("Failure.of", function()
	it("returns nil for a step that runs clean", function()
		local ran = false

		local failure = Failure.of(function()
			ran = true
		end)

		expect(failure).toBeNil()
		expect(ran).toBe(true)
	end)

	it("returns what the step raised with its traceback", function()
		-- Level 0 keeps the position out of the message: the file name can only come from the trace.
		local failure = Failure.of(function()
			error("the step broke", 0)
		end)

		expect(failure).toContain("the step broke")
		expect(failure).toContain("Failure.spec")
	end)
end)
