--!strict
-- HourWhen: when a Golden Hour begins, on the clock of the player: "Saturday, 2 PM" (spec 012, AS). Its day is
-- Saturday or Sunday for everybody, so each has a sentence of its own, which the table of translations knows whole.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local LocalTime = require(ReplicatedStorage.Shared.Infra.LocalTime)

local TEXTS = Copy.GoldenHour
-- The days of the week, as LocalTime counts them.
local SUNDAY, SATURDAY = 1, 7

local HourWhen = {}

-- The sentence of `sentences` for the day of `startsAt`, with its hour; `other` on any other day, which only an hour
-- moved in Config/GoldenHour would give.
local function say(
	sentences: { read Saturday: string, read Sunday: string },
	startsAt: number,
	other: string
): string
	local moment = LocalTime.of(startsAt)
	local sentence = if moment.weekday == SATURDAY
		then sentences.Saturday
		elseif moment.weekday == SUNDAY then sentences.Sunday
		else nil
	if sentence == nil then
		return other
	end
	return string.format(sentence, Format.hour(moment.hour, moment.minute, LocalTime.locale()))
end

-- What the sign says of the one that begins at `startsAt`.
function HourWhen.sign(startsAt: number): string
	return say(TEXTS.When, startsAt, TEXTS.Starts)
end

-- What the banner says as one is over and the next one begins at `startsAt`.
function HourWhen.back(startsAt: number): string
	return say(TEXTS.Back, startsAt, TEXTS.Over)
end

return HourWhen
