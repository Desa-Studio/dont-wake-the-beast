--!strict
-- Danger: whether a beast the player has is about to wake up, or the ones awake in their cart to break it, and
-- the one thing that helps (specs 005 and 009).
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

-- Whether what is awake in the cart is about to break its cage: little is left and it goes on losing. One that
-- nobody hits asks for nothing, however little is left.
local function isCageBreaking(ctx: ClientContext, now: number): boolean
	local cart, cage = ctx.CartControls.view(), ctx.CartControls.cageAt(now)
	return cart ~= nil
		and cage ~= nil
		and cart.mode == "out"
		and cart.cage.rate > 0
		and cage / cart.cageMax < Theme.Cart.Danger
end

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
	local isBreaking = isCageBreaking(ctx, now)
	if trip.calmCharges() > 0 then
		return if isBreaking then TEXTS.CageCalm else TEXTS.Calm
	elseif OwnPlot.isHome(ctx) then
		-- Nowhere to run.
		return nil
	end
	return if isBreaking then TEXTS.CageRun else TEXTS.Run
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
