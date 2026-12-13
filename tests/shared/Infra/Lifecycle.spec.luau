--!strict
-- Tests for Lifecycle: the two-phase boot that Main runs on each side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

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
		local ok, problem = pcall(Lifecycle.run, modules, nil, nil)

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

describe("Lifecycle.run with a step that yields", function()
	it("throws naming a module whose init yields", function()
		local calls = {}
		local slow: Lifecycle.Module = {
			name = "Slow",
			init = function()
				task.wait()
				table.insert(calls, "Slow.init")
			end,
			start = function() end,
		}

		local ok, problem = pcall(Lifecycle.run, { slow, recorder("C", calls) }, nil, nil)
		-- Long enough for the init to resume if nothing stopped it.
		task.wait()
		task.wait()

		expect(ok).toBe(false)
		expect(problem).toContain("Lifecycle: Slow.init yielded")
		expect(calls).toEqual({})
	end)

	it("a start that yields does not hold back the next module's start, and is counted", function()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local calls = {}
		local yieldsBefore = Log.counter("Lifecycle", "start_yielded")
		local slow: Lifecycle.Module = {
			name = "Slow",
			init = function() end,
			start = function()
				task.wait()
				table.insert(calls, "Slow.start")
			end,
		}

		Lifecycle.run({ slow, recorder("C", calls) })

		expect(calls).toEqual({ "C.init", "C.start" })
		expect(Log.counter("Lifecycle", "start_yielded")).toBe(yieldsBefore + 1)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(warn.mock.calls[1][2]).toContain("Slow.start yielded")
		warn.mockRestore()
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

	it("boots when the modules build exactly the expected context", function()
		local calls = {}
		local a, b = recorder("A", calls), recorder("B", calls)
		local deps = { clock = "fake clock" }

		local ctx = Lifecycle.run({ a, b }, deps, { deps = deps, A = a, B = b })

		expect(ctx.B).toBe(b)
		expect(calls).toEqual({ "A.init", "B.init", "A.start", "B.start" })
	end)
end)

describe("Lifecycle.run against the expected context", function()
	it("names an expected entry that no module provides, before any init", function()
		local calls = {}
		local a, b = recorder("A", calls), recorder("B", calls)

		-- pcall instead of toThrow: Jest trims a string error down to what follows "file:line:".
		local ok, problem = pcall(Lifecycle.run, { a }, nil, { A = a, B = b })

		expect(ok).toBe(false)
		expect(problem).toContain('"B"')
		expect(calls).toEqual({})
	end)

	it("names a module that the expected context lacks, before any init", function()
		local calls = {}
		local a, b = recorder("A", calls), recorder("B", calls)

		local ok, problem = pcall(Lifecycle.run, { a, b }, nil, { A = a })

		expect(ok).toBe(false)
		expect(problem).toContain('"B"')
		expect(calls).toEqual({})
	end)

	it("names an entry that holds another module than the expected one", function()
		local calls = {}
		local a, listed, other = recorder("A", calls), recorder("B", calls), recorder("B", calls)

		-- What the types cannot see: the expected record holds a module that is not the one listed.
		local ok, problem = pcall(Lifecycle.run, { a, listed }, nil, { A = a, B = other })

		expect(ok).toBe(false)
		expect(problem).toContain('"B"')
		expect(calls).toEqual({})
	end)
end)
