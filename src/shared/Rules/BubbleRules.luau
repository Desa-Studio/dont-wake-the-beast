--!strict
-- BubbleRules: the bubbles that come out while a player trains (spec 009, line E), as a function of time:
-- one every Every seconds since they got on. The server and the client count them alike, so that nobody has
-- to tell the other that one is out.
local Treadmill = require(script.Parent.Parent.Config.Treadmill)
local Progress = require(script.Parent.Parent.Types.Progress)

local BUBBLES = Treadmill.Bubbles

local BubbleRules = {}

-- The number of the last bubble that came out by `now` of a training that started at `from`; 0 before the
-- first. The next one takes its place.
function BubbleRules.numberAt(from: number, now: number): number
	return math.max(0, (now - from) // BUBBLES.Every)
end

-- For how many seconds that bubble has been on the screen at `now`; nil while there is none to see.
function BubbleRules.ageAt(from: number, now: number): number?
	local number = BubbleRules.numberAt(from, now)
	local age = now - from - number * BUBBLES.Every
	return if number > 0 and age < BUBBLES.Seconds then age else nil
end

-- The Speed a bubble popped at `now` of `training` gives on the treadmill of `level`: Share, or FirstShare,
-- of what is trained in Every seconds, with the Energy Drink if it runs, in whole Speed.
function BubbleRules.gain(training: Progress.Training, now: number, level: number): number
	local boost = if now < training.boostedUntil then Treadmill.DrinkFactor else 1
	local share = if level < BUBBLES.FirstLevels then BUBBLES.FirstShare else BUBBLES.Share
	return boost * math.floor(training.rate * BUBBLES.Every * share)
end

return BubbleRules
