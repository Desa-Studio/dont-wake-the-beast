--!strict
-- OwnPlot: which plot is the local player's own, from the state key `plot`, and whether they stand
-- on it. What the HUD shows only at home asks here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local PLOT_SIZE: WorldLayout.Point =
	table.freeze({ x = WorldConfig.PlotWidth, z = WorldConfig.PlotDepth })

local OwnPlot = {}

-- The layout of the local player's plot, or nil while the server sent none of the row.
function OwnPlot.layout(ctx: ClientContext): WorldLayout.Plot?
	local plot = ctx.ClientState.get("plot")
	if type(plot) ~= "number" or plot % 1 ~= 0 or plot < 1 or plot > WorldConfig.PlotCount then
		return nil
	end
	return WorldLayout.plot(plot)
end

-- Where the local character stands on the ground, or nil while there is none.
function OwnPlot.standing(ctx: ClientContext): WorldLayout.Point?
	local ownPosition = ctx.deps.ownPosition
	local position = if ownPosition then ownPosition() else nil
	return if position then { x = position.X, z = position.Z } else nil
end

-- Whether the local character stands on its own plot, as Services/World counts it.
function OwnPlot.isHome(ctx: ClientContext): boolean
	local layout, here = OwnPlot.layout(ctx), OwnPlot.standing(ctx)
	return layout ~= nil and here ~= nil and WorldLayout.inRectangle(here, layout.origin, PLOT_SIZE)
end

-- Whether the player is at something that the window of a circle would interrupt: they carry a beast, pull the cart,
-- train or have a beast waiting for room.
function OwnPlot.isBusy(ctx: ClientContext): boolean
	local cart = ctx.CartControls.view()
	return #ctx.TripControls.cargo() > 0
		or ctx.EconomyControls.fullPen() ~= nil
		or ctx.ProgressControls.training() ~= nil
		or (cart ~= nil and cart.mode == "out")
end

return OwnPlot
