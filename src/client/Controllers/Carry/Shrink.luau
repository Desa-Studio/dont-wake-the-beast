--!strict
-- Shrink: a beast that was a colossus asleep goes back to its size as it gets to the arms (spec 007, J4,
-- H22). Carry/Follow says how big that is and where the drawing goes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)

-- How many times its size it was, and how long it has left as something bigger.
type Going = { read times: number, left: number }

local SECONDS = Wonders.Colossus.ShrinkSeconds

local Shrink = {}

local going: { [Model]: Going } = setmetatable({}, { __mode = "k" }) :: any

-- Has `drawing` start `times` its size.
function Shrink.start(drawing: Model, times: number)
	going[drawing] = if times > 1 then { times = times, left = SECONDS } else nil
end

-- Moves `drawing`, of scale `whole` once it has shrunk, on by `seconds`, and returns how many times that
-- it is drawn now.
function Shrink.step(drawing: Model, whole: number, seconds: number): number
	local state = going[drawing]
	if state == nil then
		return 1
	end
	state.left -= seconds
	if state.left <= 0 then
		going[drawing] = nil
		drawing:ScaleTo(whole)
		return 1
	end
	-- Fast at first: the last bit is hardly seen.
	local times = 1 + (state.times - 1) * (state.left / SECONDS) ^ 2
	drawing:ScaleTo(whole * times)
	return times
end

return Shrink
