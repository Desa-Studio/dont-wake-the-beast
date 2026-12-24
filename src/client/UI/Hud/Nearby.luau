--!strict
-- Nearby: which piece of furniture of their own plot the player stands beside, the parked cart or the
-- treadmill. They are so near each other that the player may be beside both: then it is the nearest one, so
-- that the HUD offers one thing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext
type Point = WorldLayout.Point

export type Thing = "cart" | "treadmill"

local Nearby = {}

-- How many studs `point` is out of the rectangle of `size` around `center`; 0 inside it.
local function gapTo(point: Point, center: Point, size: Point): number
	local x = math.abs(point.x - center.x) - size.x / 2
	local z = math.abs(point.z - center.z) - size.z / 2
	return math.max(x, z, 0)
end

-- What the player stands beside on their own plot, or nil: the treadmill within Config's MountReach and
-- the cart, for who has one parked there, within Theme.Cart.Near.
function Nearby.of(ctx: ClientContext): Thing?
	local layout, here = OwnPlot.layout(ctx), OwnPlot.standing(ctx)
	if layout == nil or here == nil then
		return nil
	end
	local toTreadmill = gapTo(here, layout.treadmill, layout.treadmillSize)
	local cart = ctx.CartControls.view()
	local toCart = if cart and cart.mode ~= "out"
		then gapTo(here, layout.cart, layout.cartSize)
		else math.huge
	if toCart <= Theme.Cart.Near and toCart < toTreadmill then
		return "cart"
	end
	return if toTreadmill <= Treadmill.MountReach then "treadmill" else nil
end

return Nearby
