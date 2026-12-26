--!strict
-- LocalTime: what the clock and the calendar of the player's device say at an instant, and which language they
-- read. The device knows where it is and when its clocks change. Client only.
local Players = game:GetService("Players")

-- The day of the week goes from 1, Sunday, to 7, and the hour from 0 to 23.
export type Moment = { read weekday: number, read hour: number, read minute: number }

local LocalTime = {}

-- Returns what the device says at `at`, in seconds since the Unix epoch, with the clocks as they will be then.
function LocalTime.of(at: number): Moment
	local date = os.date("*t", at)
	return { weekday = date.wday, hour = date.hour, minute = date.min }
end

-- Returns the language Roblox shows the game in, such as "es-mx"; English without a player.
function LocalTime.locale(): string
	local player = Players.LocalPlayer
	return if player then player.LocaleId else "en-us"
end

return LocalTime
