--!strict
-- Danger: whether a beast the player has is about to wake up, and the one thing that helps (spec 005).
-- DangerEdge paints it round the screen and DangerOrder says it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local PROFILE_LABEL = "HudDanger"
local PLACE = Theme.Hud.Danger
local TEXTS = Copy.Hud.Danger

local Danger = {}

-- What the player has to do at `now`: from PLACE.Seconds before the lowest bar gets to 0, and while a
-- beast is awake in the cart. Nil while none is about to wake up, while a Calm runs, of theirs or of who helps them, and behind a panel
-- or the offer of a Second Chance, which say what to do by themselves.
function Danger.orderOf(ctx: ClientContext, now: number): string?
	local trip = ctx.TripControls
	if trip.calm() or trip.helper() or ctx.ShopControls.escape() or ctx.PanelControls.current() then
		return nil
	end
	local cargo = trip.cargo()
	-- Reason: a TripBeast is a SleepState with a name; a list of one is not a list of the other.
	local lowest = SleepRules.lowest(cargo :: any, now)
	if lowest == nil then
		return nil
	end
	local beast = cargo[lowest]
	local isAwake = SleepRules.stateOf(SleepRules.meterAt(beast, now)) == "Awake"
	if not isAwake and SleepRules.emptyAt(beast) - now > PLACE.Seconds then
		return nil
	end
	if trip.calmCharges() > 0 then
		return TEXTS.Calm
	end
	-- Who is home has nowhere to run.
	return if OwnPlot.isHome(ctx) then nil else TEXTS.Run
end

-- Calls `show` with the order now and each time it changes, until `trove` is cleaned.
function Danger.follow(ctx: ClientContext, trove: Packages.Trove, show: (order: string?) -> ())
	local serverTime = ctx.deps.serverTime
	local shown: string? = nil
	local function look()
		local order = Danger.orderOf(ctx, if serverTime then serverTime() else 0)
		if order ~= shown then
			shown = order
			show(order)
		end
	end
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.TripControls.CalmChanged, look)
	trove:Connect(ctx.TripControls.HelperChanged, look)
	trove:Connect(ctx.TripControls.CalmChargesChanged, look)
	trove:Connect(ctx.ShopControls.EscapeChanged, look)
	trove:Connect(ctx.PanelControls.Changed, look)
	local frame, waited = ctx.deps.frame, 0
	if frame then
		trove:Connect(frame, function(seconds: number)
			debug.profilebegin(PROFILE_LABEL)
			waited += seconds
			if waited >= BeastLook.ViewCheckSeconds then
				waited = 0
				look()
			end
			debug.profileend()
		end)
	end
	look()
end

return Danger
