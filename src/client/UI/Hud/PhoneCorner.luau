--!strict
-- PhoneCorner: what has a place now in the top right corner of the HUD, where a phone folds the coins, the
-- Speed, the bar of the next rebirth and the clock of the night (spec 011, AA). Each shows where it serves:
-- the coins and the Speed at the plaza and the plots, where they are spent and earned, and the bar on the own
-- plot, where the rebirth is. On a bigger screen only a beast in the arms takes them away (Hud/HandsFull).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local HudLayout = require(script.Parent.HudLayout)
local Moment = require(script.Parent.Moment)

type ClientContext = ClientContext.ClientContext

local PhoneCorner = {}

-- Whether the coins and the Speed show on `layer`, the root of the HUD.
function PhoneCorner.hasCounters(ctx: ClientContext, layer: Instance): boolean
	return #ctx.TripControls.cargo() == 0 and not Moment.isOut(ctx, layer)
end

-- Whether the bar of the next rebirth has a place on `layer`, for who has one.
function PhoneCorner.hasMeter(ctx: ClientContext, layer: Instance): boolean
	return if HudLayout.isCompact(layer)
		then Moment.of(ctx) == "home"
		else #ctx.TripControls.cargo() == 0
end

return PhoneCorner
