--!strict
-- Result: what an operation returns when failing is an expected outcome, not an error.

export type Success<T> = { read ok: true, read value: T }

export type Failure = { read ok: false, read code: string }

export type Result<T> = Success<T> | Failure

local Result = {}

-- Wraps the value of an operation that worked.
function Result.ok<T>(value: T): Success<T>
	return { ok = true, value = value }
end

-- Reports an expected failure by its code, such as `"not_ready"`.
function Result.fail(code: string): Failure
	return { ok = false, code = code }
end

return Result
