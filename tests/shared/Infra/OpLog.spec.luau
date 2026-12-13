--!strict
-- Tests for OpLog: the last answers given to one player, by the opId of the request.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local OpLog = require(ReplicatedStorage.Shared.Infra.OpLog)
local Result = require(ReplicatedStorage.Shared.Types.Result)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LIMIT = 64

describe("OpLog", function()
	it("returns the remembered result for a known opId", function()
		local log = OpLog.new(LIMIT)
		local answer = Result.ok(12)

		log:remember("op-1", answer)

		expect(log:find("op-1")).toBe(answer)
		expect(log:find("op-2")).toBeNil()
	end)

	it("forgets the oldest entry past its limit", function()
		local log = OpLog.new(LIMIT)
		for index = 1, LIMIT do
			log:remember(`op-{index}`, Result.ok(index))
		end
		expect(log:find("op-1")).toEqual({ ok = true, value = 1 })

		log:remember(`op-{LIMIT + 1}`, Result.ok(LIMIT + 1))

		expect(log:find("op-1")).toBeNil()
		expect(log:find("op-2")).toEqual({ ok = true, value = 2 })
		expect(log:find(`op-{LIMIT + 1}`)).toEqual({ ok = true, value = LIMIT + 1 })
	end)

	it("replaces the result of an opId it already has without spending a slot", function()
		local log = OpLog.new(LIMIT)
		log:remember("op-1", Result.fail("in_progress"))

		log:remember("op-1", Result.ok("done"))
		for index = 2, LIMIT do
			log:remember(`op-{index}`, Result.ok(index))
		end

		expect(log:find("op-1")).toEqual({ ok = true, value = "done" })
	end)
end)

describe("OpLog.begin", function()
	it("keeps an operation in progress while 64 newer ones are remembered", function()
		local log = OpLog.new(LIMIT)
		log:begin("op-0")

		for index = 1, LIMIT do
			log:remember(`op-{index}`, Result.ok(index))
		end

		expect(log:find("op-0")).toEqual({ ok = false, code = "in_progress" })
		-- The oldest finished one went instead.
		expect(log:find("op-1")).toBeNil()
		expect(log:find(`op-{LIMIT}`)).toEqual({ ok = true, value = LIMIT })

		log:remember("op-0", Result.ok("done"))
		expect(log:find("op-0")).toEqual({ ok = true, value = "done" })
	end)
end)
