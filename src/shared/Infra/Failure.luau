--!strict
-- Failure: runs a step and catches what it raised, with the traceback of where it was raised.
-- Lifecycle, NetRouter and Trip use it to report a module, an action handler or a player that throws.

local Failure = {}

-- Runs `step` and returns what it raised, with its traceback, or nil when it ran clean.
function Failure.of(step: () -> ()): string?
	local failure: string? = nil
	xpcall(step, function(raised: unknown)
		failure = debug.traceback(tostring(raised), 2)
	end)
	return failure
end

return Failure
