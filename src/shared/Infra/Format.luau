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

-- The amounts that are shortened, from the largest, and the letter of each.
local UNITS: { { read Value: number, read Letter: string } } = {
	{ Value = 1e9, Letter = "B" },
	{ Value = 1e6, Letter = "M" },
	{ Value = 1e3, Letter = "K" },
}
table.freeze(UNITS)
-- From here on an amount is shortened: up to four digits are read at a glance.
local SHORT_FROM = 10000

-- `value` in the largest unit that shortens it, with up to `decimals` places, rounded down and without
-- the zeros at the end.
local function shorten(value: number, decimals: number): string
	for _, unit in UNITS do
		if value >= math.max(unit.Value, SHORT_FROM) and value ~= math.huge then
			local scale = 10 ^ decimals
			local amount = math.floor(value / unit.Value * scale + EPSILON)
			local places = decimals
			while places > 0 and amount % 10 == 0 do
				amount //= 10
				places -= 1
			end
			return Format.thousands(amount / 10 ^ places, places) .. unit.Letter
		end
	end
	return Format.thousands(value)
end

-- Writes an amount of 0 or more the way a button or a bar has room for: "1,240", "12.5K", "3.2M". It is
-- rounded down, so it never says there is more than there is. Throws as Format.thousands does.
function Format.short(value: number): string
	return shorten(value, 1)
end

-- Writes how much of `needed` the player has, `have` first: like `short`, with the decimals `needed` asks
-- for, up to three. "1.2M / 1.2M" would look done with 1,240,000 of 1,250,000.
function Format.progress(have: number, needed: number): (string, string)
	local decimals = 1
	while decimals < 3 and shorten(needed, decimals) ~= shorten(needed, 3) do
		decimals += 1
	end
	return shorten(have, decimals), shorten(needed, decimals)
end

-- The same rounded up, for what is still missing: whoever gets as many has enough.
function Format.shortUp(value: number): string
	local whole = math.ceil(value - EPSILON)
	local step = 1
	for _, unit in UNITS do
		if whole >= math.max(unit.Value, SHORT_FROM) then
			step = unit.Value / 10
			break
		end
	end
	return Format.short(math.ceil(whole / step) * step)
end

-- From here on a price is shortened: a button has no room for all its digits.
local SHORT_PRICE_FROM = 1e6

-- Writes a price with all its digits under a million ("750,000") and shortened from there ("32M").
function Format.price(value: number): string
	return if value < SHORT_PRICE_FROM then Format.thousands(value) else Format.short(value)
end

-- The same rounded up, for the coins that are still missing.
function Format.priceUp(value: number): string
	local whole = math.ceil(value - EPSILON)
	return if whole < SHORT_PRICE_FROM then Format.thousands(whole) else Format.shortUp(whole)
end

-- Writes `value`, what something makes per second: under 10, with one decimal unless it is whole, as
-- 0.8 is not nothing; from 10 on, whole.
function Format.rate(value: number): string
	local isFine = value < 10 and value % 1 ~= 0
	return Format.thousands(value, if isFine then 1 else 0)
end

-- Writes what something makes per second the way a card or a sentence says it: "0.8/s", "16/s", "12.5K/s".
function Format.perSecond(value: number): string
	-- Under 10 the tenths count; a long one would not fit.
	return `{if value < 10 then Format.rate(value) else Format.short(value)}/s`
end

-- The units of a wait, from the largest, in seconds, and the letter of each.
local WAITS: { { read Seconds: number, read Letter: string } } = {
	{ Seconds = 3600, Letter = "h" },
	{ Seconds = 60, Letter = "m" },
	{ Seconds = 1, Letter = "s" },
}
table.freeze(WAITS)

-- Writes how long is left, `seconds` of 0 or more, in its largest unit and the next: "7h 32m", "9m 40s", "40s".
-- A whole one goes alone, "8h", and it is 0 only once nothing is left.
function Format.wait(seconds: number): string
	local left = math.ceil(seconds)
	for at, unit in WAITS do
		local whole, under = left // unit.Seconds, WAITS[at + 1]
		if whole > 0 and under then
			local rest = left % unit.Seconds // under.Seconds
			local text = `{whole}{unit.Letter}`
			return if rest > 0 then `{text} {rest}{under.Letter}` else text
		end
	end
	return `{left}s`
end

-- Writes `seconds` that are left as a clock does: "2:05". Rounded up, so that it says 0:00 only at the end.
function Format.clock(seconds: number): string
	local whole = math.ceil(seconds - EPSILON)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- Writes an hour of the day, from 0 to 23, for who reads `locale`: "2 PM", "2:30 PM"; in Portuguese, "14h", "14h30";
-- in Spain, "14:00", "14:30".
function Format.hour(hour: number, minute: number, locale: string): string
	if string.match(locale, "^%a+") == "pt" then
		return if minute > 0 then string.format("%dh%02d", hour, minute) else `{hour}h`
	elseif locale == "es-es" then
		return string.format("%d:%02d", hour, minute)
	end
	local half, shown = if hour < 12 then "AM" else "PM", (hour + 11) % 12 + 1
	return if minute > 0 then string.format("%d:%02d %s", shown, minute, half) else `{shown} {half}`
end

-- The most letters of the name of a player that a sentence has room for.
local NAME_LETTERS = 12

-- Writes the name of a player inside a sentence: a long one ends in dots. It never cuts a letter in two.
function Format.name(name: string): string
	local letters = utf8.len(name)
	if letters == nil or letters <= NAME_LETTERS then
		return name
	end
	local stop = utf8.offset(name, NAME_LETTERS)
	return if stop then string.sub(name, 1, stop - 1) .. "…" else name
end

-- Writes what is left of a wait as a clock, rounded up: "1:05".
function Format.clock(seconds: number): string
	local whole = math.ceil(seconds)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

return Format
