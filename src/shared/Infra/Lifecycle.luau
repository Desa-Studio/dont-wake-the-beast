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

-- Boots `modules` in list order and returns the context they share: one entry per module name,
-- plus `deps`, the record of outside dependencies that Main types and tests fill with doubles.
-- A failing `init` stops the boot; a failing `start` is logged and the rest go on.
function Lifecycle.run(modules: { Module }, deps: unknown?): Context
	local ctx = buildContext(modules, deps)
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
