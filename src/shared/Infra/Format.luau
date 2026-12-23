--!strict
-- Format: how the screens write a number for the player, in US English.

-- Added before rounding down, so a value such as 4.35 that a float holds as 4.3499999... still
-- shows as 4.35 with two decimals.
local EPSILON = 1e-9

local Format = {}

-- Groups the digits of a whole number of 0 or more in threes, with commas.
local function groupDigits(whole: number): string
	local digits = string.format("%d", whole)
	local first = #digits % 3
	local groups = if first > 0 then { string.sub(digits, 1, first) } else {}
	for start = first + 1, #digits, 3 do
		table.insert(groups, string.sub(digits, start, start + 2))
	end
	return table.concat(groups, ",")
end

-- Writes `value` with its thousands separated by commas ("1,234,567"). It is rounded down to
-- `decimals` places (none by default), and then always shows that many. Throws on a negative
-- number, NaN or infinity, and on `decimals` that is not a whole number of 0 or more.
function Format.thousands(value: number, decimals: number?): string
	if value ~= value or value < 0 or value == math.huge then
		error(`Format.thousands: {value} is not a number of 0 or more`, 2)
	end
	local places = decimals or 0
	if places < 0 or places % 1 ~= 0 then
		error(`Format.thousands: {places} is not a number of decimals`, 2)
	end
	local scale = 10 ^ places
	local scaled = math.floor(value * scale + EPSILON)
	local whole = scaled // scale
	local text = groupDigits(whole)
	if places == 0 then
		return text
	end
	local fraction = string.format("%0" .. places .. "d", scaled - whole * scale)
	return `{text}.{fraction}`
end

-- Writes `value`, what something makes per second: under 10, with one decimal unless it is whole, as
-- 0.8 is not nothing; from 10 on, whole.
function Format.rate(value: number): string
	local isFine = value < 10 and value % 1 ~= 0
	return Format.thousands(value, if isFine then 1 else 0)
end

return Format
