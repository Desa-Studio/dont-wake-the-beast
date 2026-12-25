--!strict
-- Danger: whether a beast the player has is about to wake up, or the ones awake in their cart to break it, and
-- the one thing that helps (specs 005 and 009).
-- DangerEdge paints it round the screen and DangerOrder says it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Config = require(ReplicatedStorage.Shared.Config.Danger)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local DangerRules = require(ReplicatedStorage.Shared.Rules.DangerRules)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local CartTypes = require(ReplicatedStorage.Shared.Types.Cart)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local OwnHaul = require(script.Parent.Parent.OwnHaul)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Theme = require(script.Parent.Parent.Theme)

type ClientContext = ClientContext.ClientContext

local PROFILE_LABEL = "HudDanger"
local CART = Theme.Cart
local TEXTS = Copy.Hud.Danger

-- Which beast the player was told to calm in time, and until when they have to do it: letting go of Sprint, or
-- one pothole less ahead, does not take the order back. And how far their delivery zone was at the last look, how
-- many studs per second nearer they got since the one before, whether they were to go on home, which lasts for as
-- long as they get there in time, and since when they are told to stop, nil while they are not.
type Told = {
	id: string?,
	untilAt: number,
	studs: number,
	nearing: number,
	isComing: boolean,
	stopAt: number?,
}

-- What the player should do for a beast: stop and calm it, or go on home, which is nearer than any Calm.
type Need = "stop" | "home"

-- The way home of the player now: where they are, where it ends, how fast they go and what a pothole takes.
type Way = {
	read here: WorldLayout.Point,
	read zone: WorldLayout.Zone,
	read pace: number,
	read bump: number,
}

local Danger = {}

-- Whether little is left at `now` of the cage of `cart`, by its life or by the seconds until it breaks. Only one
-- that is out has a cage to lose.
function Danger.isCageLow(cart: CartTypes.CartView, now: number): boolean
	local left = CartRules.cageAt(cart.cage, now)
	local seconds = CartRules.emptyAt(cart.cage) - now
	return cart.mode == "out"
		and (left / cart.cageMax < CART.Danger or seconds < CART.DangerSeconds)
end

-- Whether what is awake in the cart is about to break its cage: little is left and it goes on losing. One that
-- nobody hits asks for nothing, however little is left.
local function isCageBreaking(ctx: ClientContext, now: number): boolean
	local cart = ctx.CartControls.view()
	return cart ~= nil and cart.cage.rate > 0 and Danger.isCageLow(cart, now)
end

-- The way home of the player, or nil while they have none.
local function wayOf(ctx: ClientContext): Way?
	local haul, here, plot = OwnHaul.of(ctx), OwnPlot.standing(ctx), OwnPlot.layout(ctx)
	if haul == nil or here == nil or plot == nil then
		return nil
	end
	local isSprinting = ctx.TripControls.sprinting()
	local suspension = if haul.inCart then haul.suspension else 0
	local isChased = ctx.GuardView.behind() > 0
	return {
		here = here,
		zone = plot.delivery,
		pace = HaulRules.pace(haul, isSprinting),
		bump = HazardRules.loss("pothole", isSprinting, suspension, isChased),
	}
end

-- Whether the player has to stop now to calm in time `beast`, whose bar falls: the potholes they get to before
-- they stop count too (Rules/DangerRules).
local function isCalmDue(
	ctx: ClientContext,
	beast: TripTypes.TripBeast,
	now: number,
	way: Way
): boolean
	local step = ctx.TutorialView.view()
	-- The first beast of a new player cannot wake up.
	if step and TutorialRules.isFirstTrip(step.step) then
		return false
	end
	local rows = DangerRules.rowsWithin(way.here.z, way.pace)
	return SleepRules.meterAt(beast, now) <= DangerRules.calmAt(beast.rate, way.bump, rows)
end

-- Whether the player gets home with `beast` asleep before a Calm they were told of now would begin.
local function isAlmostHome(beast: TripTypes.TripBeast, now: number, told: Told, way: Way): boolean
	local pace, value = math.min(way.pace, told.nearing), SleepRules.meterAt(beast, now)
	local seconds = DangerRules.secondsHome(way.here, way.zone, pace, value, beast.rate, way.bump)
	return seconds ~= nil and (told.isComing or seconds <= DangerRules.AnswerSeconds)
end

-- What `beast`, the lowest of the cargo, needs now that it is about to wake up or already awake; nil while it is
-- not. Who has a Calm to stop for knows it sooner; a bar that does not fall, as at night, is in no danger.
local function needOf(
	ctx: ClientContext,
	beast: TripTypes.TripBeast,
	now: number,
	told: Told
): Need?
	local value = SleepRules.meterAt(beast, now)
	if SleepRules.stateOf(value) == "Awake" then
		return "stop"
	end
	local isLow = SleepRules.emptyAt(beast) - now <= Config.Seconds
	if beast.rate <= 0 or not (isLow or value <= Config.MostSleep) then
		-- Another beast, or one that sleeps well again: nobody was sent home with this one.
		told.isComing = false
		return if isLow then "stop" else nil
	end
	local way = wayOf(ctx)
	local isTold = told.stopAt ~= nil and now - told.stopAt < Config.OrderSeconds
	told.isComing = way ~= nil and not isTold and isAlmostHome(beast, now, told, way)
	if told.isComing then
		return if isLow then "home" else nil
	elseif isLow then
		return "stop"
	elseif ctx.TripControls.calmCharges() <= 0 then
		return nil
	end
	if way and isCalmDue(ctx, beast, now, way) then
		told.id, told.untilAt = beast.id, now + DangerRules.AnswerSeconds
	end
	return if told.id == beast.id and now < told.untilAt then "stop" else nil
end

-- What the player has to do at `now` while a beast they have is about to wake up, or is awake in the cart.
-- Nil while none is, while a Calm runs, of theirs or of who helps them, and behind a panel or the offer of a
-- Second Chance, which say what to do by themselves. Writes in `told` what it tells sooner.
local function orderOf(ctx: ClientContext, now: number, told: Told): string?
	local trip = ctx.TripControls
	if trip.calm() then
		told.id = nil
	end
	if trip.calm() or trip.helper() or ctx.ShopControls.escape() or ctx.PanelControls.current() then
		return nil
	end
	local cargo = trip.cargo()
	-- Reason: a TripBeast is a SleepState with a name; a list of one is not a list of the other.
	local lowest = SleepRules.lowest(cargo :: any, now)
	if lowest == nil then
		-- What was said of a trip ends with it.
		told.isComing, told.stopAt = false, nil
		return nil
	end
	local need = needOf(ctx, cargo[lowest], now, told)
	told.stopAt = if need == "stop" then told.stopAt or now else nil
	if need == nil then
		return nil
	end
	local isBreaking = isCageBreaking(ctx, now)
	if need == "stop" and trip.calmCharges() > 0 then
		return if isBreaking then TEXTS.CageCalm else TEXTS.Calm
	elseif OwnPlot.isHome(ctx) then
		-- Nowhere to run.
		return nil
	end
	return if isBreaking then TEXTS.CageRun else TEXTS.Run
end

-- Whether the player is busy with a beast at `now`, or will be within `seconds`: a Calm of theirs or of who helps them
-- runs, or the game says what to do for one that is awake or about to be. For what would cover that order. Potholes,
-- which have it come sooner, do not count: it is for where there are none.
function Danger.isNear(ctx: ClientContext, now: number, seconds: number): boolean
	local trip = ctx.TripControls
	if trip.calm() or trip.helper() then
		return true
	end
	local least = math.max(Config.Seconds, DangerRules.AnswerSeconds) + seconds
	for _, beast in trip.cargo() do
		local isAwake = SleepRules.stateOf(SleepRules.meterAt(beast, now)) == "Awake"
		if isAwake or SleepRules.emptyAt(beast) - now <= least then
			return true
		end
	end
	return false
end

-- Notes in `told` how far the player is from their delivery zone and how fast they came nearer in `seconds`.
local function follow(ctx: ClientContext, told: Told, seconds: number)
	local plot, here = OwnPlot.layout(ctx), OwnPlot.standing(ctx)
	local studs = if plot and here then DangerRules.studsTo(here, plot.delivery) else math.huge
	told.nearing = (told.studs - studs) / seconds
	told.studs = studs
end

-- Calls `show` with the order now and each time it changes, until `trove` is cleaned.
function Danger.follow(ctx: ClientContext, trove: Packages.Trove, show: (order: string?) -> ())
	local serverTime = ctx.deps.serverTime
	local shown: string? = nil
	local told: Told = { untilAt = 0, studs = 0, nearing = 0, isComing = false }
	local function look()
		local order = orderOf(ctx, if serverTime then serverTime() else 0, told)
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
				follow(ctx, told, waited)
				waited = 0
				look()
			end
			debug.profileend()
		end)
	end
	look()
end

return Danger
