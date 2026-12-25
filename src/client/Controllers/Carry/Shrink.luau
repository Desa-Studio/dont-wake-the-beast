--!strict
-- Shrink: a beast that was a colossus asleep goes back to its size as it gets to the arms (spec 007, J4,
-- H22). Carry/Follow says how big that is and where the drawing goes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)

-- How many times its size it was, how long it has left as something bigger and whether it was drawn already.
type Going = { read times: number, left: number, isNew: boolean }

local SECONDS = Wonders.Colossus.ShrinkSeconds

local Shrink = {}

local going: { [Model]: Going } = setmetatable({}, { __mode = "k" }) :: any

-- Has `drawing` start `times` its size.
function Shrink.start(drawing: Model, times: number)
	going[drawing] = if times > 1 then { times = times, left = SECONDS, isNew = true } else nil
end

-- Moves `drawing`, of scale `whole` once it has shrunk, on by `seconds`, and returns how many times that
-- it is drawn now.
function Shrink.step(drawing: Model, whole: number, seconds: number): number
	local state = going[drawing]
	if state == nil then
		return 1
	end
	-- The frame it starts in may be a long one: that one shows it whole.
	state.left -= if state.isNew then 0 else seconds
	state.isNew = false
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
