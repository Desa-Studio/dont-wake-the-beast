--!strict
-- PenPlace: where the label of the player's own pen goes for a camera (UI/World/PlotLabels). Over the pen
-- the board of the plot and what crowns it (PlotLooks) cover it for who comes home, so in front of the gate
-- it hangs under the board. Closer still it would be in their face: then nowhere.
local WorldLayout = require(game:GetService("ReplicatedStorage").Shared.Rules.WorldLayout)
local Theme = require(script.Parent.Parent.Theme)

-- Where a label hangs from, and its offset from there, in shares of its own size.
export type Place = { read at: Vector3, read offset: Vector2 }

local PLACE = Theme.Guide.Plot
local GATE = PLACE.Gate
local OVER, UNDER = Vector2.zero, Vector2.new(0, -0.5)

local PenPlace = {}

-- Whether the camera is less than `studs` from the gate, or that and GATE.Slack for one that was already:
-- a camera that stays on the edge does not have the label come and go.
local function isWithin(away: number, studs: number, was: boolean): boolean
	return away < studs + (if was then GATE.Slack else 0)
end

-- The place of the label over the pen of `plot`.
function PenPlace.over(plot: WorldLayout.Plot): Place
	return { at = Vector3.new(plot.pen.x, PLACE.PenLift, plot.pen.z), offset = OVER }
end

-- The place for a camera at `camera`, or nil for none, after `last`, the one it has now, nil for none.
function PenPlace.of(plot: WorldLayout.Plot, camera: Vector3, last: Place?): Place?
	local gate = plot.sign
	local ahead = gate.z - camera.Z
	local away = math.sqrt((camera.X - gate.x) ^ 2 + ahead ^ 2)
	local wasAhead = last == nil or last.offset == UNDER
	-- From inside the plot nothing covers what is over the pen, and from its sides the board is seen on edge.
	local isAhead = isWithin(math.abs(camera.X - gate.x), ahead, wasAhead)
	if not isAhead or not isWithin(away, GATE.Far, wasAhead) then
		return PenPlace.over(plot)
	elseif isWithin(away, GATE.Near, last == nil) then
		return nil
	end
	return { at = Vector3.new(gate.x, GATE.Lift, gate.z - GATE.Ahead), offset = UNDER }
end

return PenPlace
