--!strict
-- Way: how GoalControls takes the player to where a goal is done: with the arrow or, where an arrow says nothing,
-- by opening the window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnPlot = require(script.Parent.Parent.Parent.UI.OwnPlot)

type ClientContext = ClientContext.ClientContext

-- Nearer to the circle of a stand than this, the arrow and its trail no longer show (TutorialView).
local BESIDE_STUDS = 8
-- The places with no window of their own.
local NO_WINDOW: { [Goal.Place]: boolean } =
	{ Beast = true, Treadmill = true, Giant = true, Plate = true }
table.freeze(NO_WINDOW)

local Way = {}

-- Whether the player stands beside the circle of the stand of `panel`.
local function isBeside(ctx: ClientContext, panel: ClientContext.PanelName): boolean
	local plot, here = ctx.ClientState.get("plot"), OwnPlot.standing(ctx)
	local spot = if type(plot) == "number" then StandRules.spot(plot, panel) else nil
	if spot == nil or here == nil then
		return false
	end
	local center = spot.center
	return Vector2.new(here.x - center.x, here.z - center.z).Magnitude < BESIDE_STUDS
end

-- The place that the server says under the state key `key`; nil without one.
function Way.placeOf(ctx: ClientContext, key: string): WorldLayout.Point?
	local value = ctx.ClientState.get(key)
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; both fields are checked before they are used.
	local place = value :: { [string]: any }
	local isPlace = type(place.x) == "number"
		and type(place.z) == "number"
		and math.abs(place.x) + math.abs(place.z) < math.huge
	return if isPlace then { x = place.x, z = place.z } else nil
end

-- Shows the way to `place`, until `isDone`. The window of the pen opens from anywhere; that of a stand, at once for
-- who is beside its circle, where no arrow shows, or pulls the cart, for whom the circle opens nothing
-- (Controllers/Stands).
function Way.guide(
	ctx: ClientContext,
	place: Goal.Place,
	wanted: Tutorial.Wanted,
	isDone: () -> boolean
)
	if place == "Pen" then
		ctx.PanelControls.open(place)
		return
	elseif not NO_WINDOW[place] then
		-- Reason: every other place is the name of a panel.
		local panel = place :: ClientContext.PanelName
		local cart = ctx.CartControls.view()
		if isBeside(ctx, panel) or (cart and cart.mode == "out") then
			ctx.PanelControls.open(panel)
			return
		end
	end
	ctx.TutorialView.leadTo(place, wanted, isDone)
end

return Way
