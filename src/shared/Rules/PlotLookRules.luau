--!strict
-- PlotLookRules: which look of Config/PlotLooks the pen of a player has after their rebirths, which rebirth
-- changes it next, the colour of each plot and, while a pen is built again, how much of each piece stands: the front goes first and
-- the back last (spec 007, P1).
local Landmarks = require(script.Parent.Parent.Config.Landmarks)
local PlotLooks = require(script.Parent.Parent.Config.PlotLooks)
local World = require(script.Parent.Parent.Config.World)
local WorldLayout = require(script.Parent.WorldLayout)

-- How far past its size a piece goes before it settles: the constant of an "ease out back".
local SPRING = 1.4
-- The piece that wears the colour of a plot: its board and its roof.
local TINTED = "PenTint"

local PlotLookRules = {}

-- Returns the number of the look of who did `rebirths`, from 1: the first one too when nobody knows.
function PlotLookRules.at(rebirths: number?): number
	local at = 1
	for index, look in PlotLooks.Looks do
		if rebirths and rebirths >= look.From then
			at = index
		end
	end
	return at
end

-- Returns the rebirth that gives the look after the one of who did `rebirths`, or nil past the last.
function PlotLookRules.nextAt(rebirths: number?): number?
	local look = PlotLooks.Looks[PlotLookRules.at(rebirths) + 1]
	return if look then look.From else nil
end

-- Returns the colour of plot `index`: that of its board and its roof.
function PlotLookRules.colorOf(index: number): Color3
	local x = WorldLayout.plot(index).origin.x
	for _, landmark in Landmarks do
		if landmark.Piece == TINTED and landmark.At.X == x and landmark.Tint then
			return landmark.Tint
		end
	end
	return Color3.new(1, 1, 1)
end

-- Whether an owner whose rebirths went from `before` to `now` was just reborn. One who comes in with
-- theirs, as their profile loads, was not.
function PlotLookRules.isRebirth(before: number?, now: number?): boolean
	return before ~= nil and now ~= nil and now == before + 1
end

-- Returns how long after the start of the building, in seconds, what is at `z` begins to rise.
function PlotLookRules.arrival(z: number): number
	local along = math.clamp(z / World.PlotDepth, 0, 1)
	return along * (PlotLooks.GrowSeconds - PlotLooks.RiseSeconds)
end

-- Returns how big a piece at `z` is, `seconds` after the start: from 0 to 1, a little past it on the way.
function PlotLookRules.grown(z: number, seconds: number): number
	local share = (seconds - PlotLookRules.arrival(z)) / PlotLooks.RiseSeconds
	if share <= 0 then
		return 0
	elseif share >= 1 then
		return 1
	end
	local left = share - 1
	return math.max(0, 1 + (SPRING + 1) * left ^ 3 + SPRING * left ^ 2)
end

-- Returns how much is left of the fence that stood from `front`, `seconds` after the start, from 1 to 0: it
-- sinks in half the time a piece takes to rise.
function PlotLookRules.left(front: number, seconds: number): number
	local gone = (seconds - PlotLookRules.arrival(front)) / (PlotLooks.RiseSeconds / 2)
	return 1 - math.clamp(gone, 0, 1)
end

-- Returns how much of a stretch of fence from `front` to `back` is out, `seconds` after the start, from 0 to 1.
function PlotLookRules.stretched(front: number, back: number, seconds: number): number
	local starts = PlotLookRules.arrival(front)
	local ends = PlotLookRules.arrival(back) + PlotLooks.RiseSeconds
	return math.clamp((seconds - starts) / (ends - starts), 0, 1)
end

return PlotLookRules
