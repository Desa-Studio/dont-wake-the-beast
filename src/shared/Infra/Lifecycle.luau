--!strict
-- Lifecycle: boots a list of modules in two phases, every `init` and then every `start`.
local Log = require(script.Parent.Log)

local SCOPE = "Lifecycle"
local DEPS_KEY = "deps"

export type Module = {
	read name: string,
	-- Reason: each side types its own context (ServerContext, ClientContext); it is built here by name.
	read init: (ctx: any) -> (),
	read start: () -> (),
}

-- Reason: one entry per module name plus `deps`; a module reads it through its typed context.
export type Context = { [string]: any }

local Lifecycle = {}

-- Runs `step` and returns what it raised, with its traceback, or nil when it ran clean.
local function failureOf(step: () -> ()): string?
	local failure: string? = nil
	xpcall(step, function(raised: unknown)
		failure = debug.traceback(tostring(raised), 2)
	end)
	return failure
end

local function buildContext(modules: { Module }, deps: unknown?): Context
	local ctx: Context = { [DEPS_KEY] = deps }
	for _, module in modules do
		if module.name == DEPS_KEY or ctx[module.name] ~= nil then
			error(`Lifecycle: the module name "{module.name}" is already taken`, 0)
		end
		ctx[module.name] = module
	end
	return table.freeze(ctx)
end

-- Throws unless `ctx` holds exactly the modules of `expected`, each under its own name.
-- `expected` arrives untyped because each side types it as its own context; it is read by name.
local function checkContext(ctx: Context, expected: unknown)
	assert(type(expected) == "table", "Lifecycle: the expected context is not a table")
	local names: { [unknown]: true } = {}
	for name, module in expected do
		names[name] = true
		if type(name) == "string" and name ~= DEPS_KEY and ctx[name] ~= module then
			error(
				`Lifecycle: the context expects "{name}" and the module list does not provide it`,
				0
			)
		end
	end
	for name in ctx do
		if name ~= DEPS_KEY and not names[name] then
			error(`Lifecycle: the module "{name}" is not in the expected context`, 0)
		end
	end
end

-- Boots `modules` in list order and returns the context they share: one entry per module name,
-- plus `deps`, the record of outside dependencies that Main types and tests fill with doubles.
-- A failing `init` stops the boot; a failing `start` is logged and the rest go on.
-- `expected` is the context spelled out as a record typed ServerContext or ClientContext: the
-- analyzer checks that record against the type the modules see, and `run` throws before any
-- `init` when `modules` does not build exactly it. A test that boots a few modules leaves it out.
function Lifecycle.run(modules: { Module }, deps: unknown?, expected: unknown?): Context
	local ctx = buildContext(modules, deps)
	if expected ~= nil then
		checkContext(ctx, expected)
	end
	for _, module in modules do
		local failure = failureOf(function()
			module.init(ctx)
		end)
		if failure then
			error(`Lifecycle: {module.name}.init failed: {failure}`, 0)
		end
	end
	for _, module in modules do
		local failure = failureOf(module.start)
		if failure then
			Log.count(SCOPE, "start_failed")
			Log.warn(SCOPE, `{module.name}.start failed: {failure}`)
		end
	end
	return ctx
end

return Lifecycle
