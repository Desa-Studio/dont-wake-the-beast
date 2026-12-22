--!strict
-- Schema: the shape and range checks of what a client sends. Nothing a client says is trusted
-- before it passes here: wrong types, NaN, infinity and undeclared keys are all refused.

local ID_MAX_LENGTH = 64
local ID_PATTERN = "^[%w_%-:]+$"

-- Reason: a check receives a value straight from a client, so nothing is known about it yet.
export type Check = (value: unknown) -> boolean

-- The arguments an action declares: one check per field name.
export type Fields = { [string]: Check }

local Schema = {}

-- A number that is not NaN nor infinite, between `min` and `max` inclusive.
function Schema.number(min: number, max: number): Check
	return function(value: unknown): boolean
		-- NaN fails every comparison; infinity is refused even when a bound is open.
		return type(value) == "number"
			and value >= min
			and value <= max
			and math.abs(value) ~= math.huge
	end
end

-- A whole number between `min` and `max` inclusive.
function Schema.int(min: number, max: number): Check
	local inRange = Schema.number(min, max)
	return function(value: unknown): boolean
		return type(value) == "number" and value % 1 == 0 and inRange(value)
	end
end

-- An identifier: 1 to `maxLength` (64 by default) letters, digits, `_`, `-` or `:`.
function Schema.id(maxLength: number?): Check
	local limit = maxLength or ID_MAX_LENGTH
	return function(value: unknown): boolean
		-- The length goes first so that a huge string never reaches the pattern.
		return type(value) == "string"
			and #value <= limit
			and string.match(value, ID_PATTERN) ~= nil
	end
end

-- Exactly `true` or `false`.
function Schema.bool(): Check
	return function(value: unknown): boolean
		return type(value) == "boolean"
	end
end

-- One of the strings in `values`.
function Schema.enum(values: { string }): Check
	local allowed: { [string]: true } = {}
	for _, value in values do
		allowed[value] = true
	end
	return function(value: unknown): boolean
		return type(value) == "string" and allowed[value] == true
	end
end

-- A field the client may leave out; when it is there, `check` decides.
function Schema.optional(check: Check): Check
	return function(value: unknown): boolean
		return value == nil or check(value)
	end
end

local isOpId = Schema.id(ID_MAX_LENGTH)

-- Says whether `value` can identify a request: an id of 64 characters or fewer.
function Schema.opId(value: unknown): boolean
	return isOpId(value)
end

-- Checks the payload `args` against `fields`. On failure also returns the name of the bad field:
-- a key the schema does not declare, or a declared field whose check refuses its value. With
-- `needsOne` a payload without any field is refused too, though every field of it may be missing.
function Schema.check(fields: Fields, args: unknown, needsOne: boolean?): (boolean, string?)
	if type(args) ~= "table" then
		return false, "args"
	end
	-- Reason: a table from a client can hold any key and any value; both are checked below.
	local payload = args :: { [unknown]: unknown }
	for key in payload do
		if type(key) ~= "string" or fields[key] == nil then
			return false, tostring(key)
		end
	end
	for name, check in fields do
		if not check(payload[name]) then
			return false, name
		end
	end
	if needsOne and next(payload) == nil then
		return false, "args"
	end
	return true, nil
end

return Schema
