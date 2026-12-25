--!strict
-- Way: how GoalControls takes the player to where a goal is done: with the arrow or, where an arrow says nothing,
-- by opening the window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local OwnPlot = require(script.Parent.Parent.Parent.UI.OwnPlot)

type ClientContext = ClientContext.ClientContext

-- Nearer to the circle of a stand than this, the arrow and its trail no longer show (TutorialView).
local BESIDE_STUDS = 8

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

-- Shows the way to `place`. The window of the pen opens from anywhere; that of a stand opens at once for who is beside its circle, where no arrow
-- shows, and for who pulls the cart, for whom the circle opens nothing (Controllers/Stands). The way goes
-- away once `isDone`.
function Way.guide(
	ctx: ClientContext,
	place: Goal.Place,
	wanted: Tutorial.Wanted,
	isDone: () -> boolean
)
	if place == "Pen" then
		ctx.PanelControls.open(place)
		return
	elseif place ~= "Beast" and place ~= "Treadmill" and place ~= "Giant" then
		local cart = ctx.CartControls.view()
		if isBeside(ctx, place) or (cart and cart.mode == "out") then
			ctx.PanelControls.open(place)
			return
		end
	end
	ctx.TutorialView.leadTo(place, wanted, isDone)
end

return Way
