--!strict
-- Log: the one place that writes to the console and keeps the in-memory counters of rejections
-- and failures, which tests and analytics read back.

local Log = {}

local counters: { [string]: { [string]: number } } = {}

-- Prints an informational line tagged with its scope.
function Log.info(scope: string, message: string)
	print(`[{scope}] {message}`)
end

-- Prints a warning tagged with its scope.
function Log.warn(scope: string, message: string)
	warn(`[{scope}] {message}`)
end

-- Adds one to the counter `key` of `scope`.
function Log.count(scope: string, key: string)
	local scoped = counters[scope]
	if not scoped then
		scoped = {}
		counters[scope] = scoped
	end
	scoped[key] = (scoped[key] or 0) + 1
end

-- Returns how many times `Log.count(scope, key)` ran since this module loaded.
function Log.counter(scope: string, key: string): number
	local scoped = counters[scope]
	return if scoped then scoped[key] or 0 else 0
end

return Log
