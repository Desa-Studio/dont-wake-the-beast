--!strict
-- Tests for Result: the value an operation returns when failing is an expected outcome.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Result = require(ReplicatedStorage.Shared.Types.Result)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("Result", function()
	it("ok carries the value", function()
		local result: Result.Result<number> = Result.ok(7)

		expect(result).toEqual({ ok = true, value = 7 })
	end)

	it("fail carries the code and no value", function()
		local result: Result.Result<number> = Result.fail("not_ready")

		expect(result).toEqual({ ok = false, code = "not_ready" })
	end)
end)
