--!strict
-- LocalTime: what the clock and the calendar of the player's device say at an instant, and which language they
-- read. The device knows where it is and when its clocks change. Client only.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")

-- The day of the week goes from 1, Sunday, to 7, and the hour from 0 to 23.
export type Moment = { read weekday: number, read hour: number, read minute: number }

local LocalTime = {}

-- Returns what the device says at `at`, in seconds since the Unix epoch, with the clocks as they will be then.
function LocalTime.of(at: number): Moment
	local date = os.date("*t", at)
	return { weekday = date.wday, hour = date.hour, minute = date.min }
end

local function languageOf(locale: string): string
	return string.match(string.lower(locale), "^%a+") or "en"
end

-- Returns the language of `player`, what Roblox says they read, with the country of `device`, the one their device is
-- in, if it speaks the same: Roblox calls "es-es" all the Spanish there is.
function LocalTime.localeOf(player: string, device: string): string
	local language = languageOf(player)
	return if languageOf(device) == language then string.lower(device) else language
end

-- Returns what the player reads, such as "es-mx", or "es" when only that is known; English without a player.
function LocalTime.locale(): string
	local player = Players.LocalPlayer
	return if player
		then LocalTime.localeOf(player.LocaleId, LocalizationService.SystemLocaleId)
		else "en"
end

return LocalTime
