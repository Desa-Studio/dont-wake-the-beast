--!strict
-- Tests for HourWhen: the day and the hour of a Golden Hour on the clock of the player (spec 012, AS), wherever they
-- live and also when their clocks change between now and then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LocalTime = require(ReplicatedStorage.Shared.Infra.LocalTime)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local HOUR = 3600
-- Saturday 2026-10-31 at 20:00 UTC, as one ends. In New York the clocks go back that night.
local OVER = os.time({ year = 2026, month = 10, day = 31, hour = 20, min = 0, sec = 0 })
local NEXT = OVER + 7 * 24 * HOUR - HOUR

-- How many hours from UTC the player lives, which may depend on the instant, and what they speak.
local offsetAt: (at: number) -> number
local speaks: string

local function live(offset: (at: number) -> number, locale: string)
	offsetAt, speaks = offset, locale
end

local function always(offset: number): (at: number) -> number
	return function(): number
		return offset
	end
end

-- What a player who lives `offset` hours from UTC reads.
local CASES: { { offset: number, locale: string, when: string } } = {
	{ offset = -5, locale = "es-mx", when = "Saturday, 2 PM" },
	{ offset = 0, locale = "en-us", when = "Saturday, 7 PM" },
	{ offset = -3, locale = "pt-br", when = "Saturday, 16h" },
	{ offset = 5.5, locale = "en-us", when = "Sunday, 12:30 AM" },
	{ offset = -7, locale = "en-us", when = "Saturday, 12 PM" },
	{ offset = -3.5, locale = "pt-br", when = "Saturday, 15h30" },
	-- In Spain, and nowhere else in Spanish; and in Portugal as in Brazil.
	{ offset = 1, locale = "es-es", when = "Saturday, 20:00" },
	{ offset = -6, locale = "es", when = "Saturday, 1 PM" },
	{ offset = 5.5, locale = "es-es", when = "Sunday, 0:30" },
	{ offset = 0, locale = "pt-pt", when = "Saturday, 19h" },
}

describe("HourWhen", function()
	local HourWhen: any

	beforeEach(function()
		jest.resetModules()
		local fresh = require(ReplicatedStorage.Shared.Infra.LocalTime)
		HourWhen = require(StarterPlayer.StarterPlayerScripts.Client.UI.HourWhen)
		jest.spyOn(fresh, "of").mockImplementation(function(at: number): LocalTime.Moment
			local date = os.date("!*t", at + offsetAt(at) * HOUR)
			return { weekday = date.wday, hour = date.hour, minute = date.min }
		end)
		jest.spyOn(fresh, "locale").mockImplementation(function(): string
			return speaks
		end)
	end)

	it("says the day and the hour of the player", function()
		for _, case in CASES do
			live(always(case.offset), case.locale)
			expect({ case.offset, HourWhen.sign(NEXT) }).toEqual({ case.offset, case.when })
			expect(HourWhen.back(NEXT)).toBe(`Golden Hour over! Back {case.when}!`)
		end
	end)

	it("has the day of whoever plays, anywhere in the world", function()
		for quarter = -12 * 4, 14 * 4 do
			live(always(quarter / 4), "en-us")
			local day = if quarter / 4 < 5 then "Saturday" else "Sunday"
			expect({ quarter, string.match(HourWhen.sign(NEXT), "^%a+") }).toEqual({ quarter, day })
		end
	end)

	it("says the hour of that day, after the clocks changed", function()
		live(function(at: number): number
			return if at < OVER + 10 * HOUR then -4 else -5
		end, "en-us")
		local startsAt = GoldenHourRules.spanOf(OVER)
		expect(startsAt).toBe(NEXT)
		expect(HourWhen.sign(startsAt)).toBe("Saturday, 2 PM")
	end)
end)

describe("LocalTime", function()
	it(
		"takes the country from the device, as Roblox calls all the Spanish there is es-es",
		function()
			for _, case in
				{
					{ player = "es-es", device = "es-419", locale = "es-419" },
					{ player = "es-es", device = "es-ES", locale = "es-es" },
					{ player = "es-es", device = "en-us", locale = "es" },
					{ player = "pt-br", device = "pt-pt", locale = "pt-pt" },
					{ player = "en-us", device = "es-es", locale = "en" },
				}
			do
				expect({ case.device, LocalTime.localeOf(case.player, case.device) }).toEqual({
					case.device,
					case.locale,
				})
			end
		end
	)

	it("reads the clock of this machine", function()
		local date = os.date("*t", NEXT)
		expect(LocalTime.of(NEXT)).toEqual({
			weekday = date.wday,
			hour = date.hour,
			minute = date.min,
		})
	end)
end)
