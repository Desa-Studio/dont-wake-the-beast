--!strict
-- Tests for Lifecycle: the two-phase boot that Main runs on each side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Step = "init" | "start"

-- Builds a module that writes each call into `calls` and throws in the step named by `throwsIn`.
local function recorder(name: string, calls: { string }, throwsIn: Step?): Lifecycle.Module
	local function record(step: Step)
		if throwsIn == step then
			error(`{name} broke`)
		end
		table.insert(calls, `{name}.{step}`)
	end
	return {
		name = name,
		init = function()
			record("init")
		end,
		start = function()
			record("start")
		end,
	}
end

describe("Lifecycle.run order and failures", function()
	it("calls every init in list order before any start", function()
		local calls = {}

		Lifecycle.run({ recorder("A", calls), recorder("B", calls), recorder("C", calls) })

		expect(calls).toEqual({ "A.init", "B.init", "C.init", "A.start", "B.start", "C.start" })
	end)

	it("stops and names the module when an init throws", function()
		local calls = {}
		local modules =
			{ recorder("A", calls), recorder("Broken", calls, "init"), recorder("C", calls) }

		-- pcall instead of toThrow: Jest trims a string error down to what follows "file:line:".
		local ok, problem = pcall(Lifecycle.run, modules, nil)

		expect(ok).toBe(false)
		expect(problem).toContain("Broken.init failed")
		expect(problem).toContain("Broken broke")
		expect(calls).toEqual({ "A.init" })
	end)

	it("keeps starting the others when one start throws", function()
		local calls = {}
		local failuresBefore = Log.counter("Lifecycle", "start_failed")

		Lifecycle.run({
			recorder("A", calls),
			recorder("Broken", calls, "start"),
			recorder("C", calls),
		})

		expect(calls).toEqual({ "A.init", "Broken.init", "C.init", "A.start", "C.start" })
		expect(Log.counter("Lifecycle", "start_failed")).toBe(failuresBefore + 1)
	end)
end)

describe("Lifecycle.run context", function()
	it("returns a context with one entry per module name", function()
		local a, b = recorder("A", {}), recorder("B", {})

		local ctx = Lifecycle.run({ a, b })

		expect(ctx.A).toBe(a)
		expect(ctx.B).toBe(b)
		expect(table.isfrozen(ctx)).toBe(true)
	end)

	it("hands every init the same context, with the dependencies under deps", function()
		local received = {}
		local function module(name: string): Lifecycle.Module
			return {
				name = name,
				init = function(ctx)
					table.insert(received, ctx)
				end,
				start = function() end,
			}
		end
		local deps = { clock = "fake clock" }

		local ctx = Lifecycle.run({ module("A"), module("B") }, deps)

		expect(received).toEqual({ ctx, ctx })
		expect(ctx.deps).toBe(deps)
	end)

	it("throws when two modules share a name, before any init", function()
		local calls = {}

		expect(function()
			Lifecycle.run({ recorder("Twin", calls), recorder("Twin", calls) })
		end).toThrow("Twin")
		expect(calls).toEqual({})
	end)
end)
