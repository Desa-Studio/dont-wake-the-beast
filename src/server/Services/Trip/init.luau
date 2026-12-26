--!strict
-- Trip: owns the trip of each player on foot. A beast is captured by holding next to it
-- (Capture), travels in the player's arms with its sleep bar falling (Meters) and goes into the
-- pen when the player walks into the delivery zone of their own plot, which also refills the Calm
-- charges (Calm). A beast whose bar reaches 0 gets away, unless Escape keeps it (decision D89); a
-- player who dies or leaves drops what they carry (Deaths); with the cart out it rides there (Cage,
-- decision D77). Distances are measured where the server has the player, and every bar on the clock the
-- clients share (decision D53).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local Failure = require(ReplicatedStorage.Shared.Infra.Failure)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Cage = require(script.Cage)
local Calm = require(script.Calm)
local Capture = require(script.Capture)
local Deaths = require(script.Deaths)
local Delivery = require(script.Delivery)
local Ending = require(script.Ending)
local Escape = require(script.Escape)
local Help = require(script.Help)
local Holds = require(script.Holds)
local Meters = require(script.Meters)
local Release = require(script.Release)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Trip"
-- How often the server looks at the bars and at who walked into a delivery zone.
local CHECK_SECONDS = MovementConfig.ZoneCheckSeconds

local beastLoaded: Signal<Session, string> = Signal.new()
local beastDelivered: Signal<Session, string> = Signal.new()
local beastEscaped: Signal<Session, string> = Signal.new()
local tripStarted: Signal<Session> = Signal.new()
local tripEnded: Signal<Session, TripTypes.EndReason, number> = Signal.new()

local Trip = {}
Trip.name = "Trip"
-- Fires when a beast goes into a player's arms, with the session and the beast's id.
Trip.BeastLoaded = beastLoaded
-- Fires when a beast goes from a player's arms into that player's pen.
Trip.BeastDelivered = beastDelivered
-- Fires when a carried beast wakes up and gets away from a player, or awake from a broken cart.
Trip.BeastEscaped = beastEscaped
-- Fires when a player who carried nothing loads a beast, and when that trip ends, with why and
-- how many times something hit it.
Trip.TripStarted = tripStarted
Trip.TripEnded = tripEnded

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The open sessions, which the check loop goes over.
local sessions: { [Session]: true } = {}
local lastCheck = 0
-- The sessions whose check threw and were warned about, so the warning is given once.
local failing: { [Session]: true } = {}

-- Ends the trip of `session` with `reason` once nothing is left in the player's arms: the only
-- place that fires TripEnded.
local function endIfEmpty(session: Session, reason: TripTypes.EndReason)
	if Meters.count(session) == 0 then
		Escape.ended(session)
		tripEnded:Fire(session, reason, Ending.ended(session))
	end
end

-- Puts a beast Capture loaded into the arms of the player of `session`, with its bar at `sleep`.
local function loaded(session: Session, beastId: string, sleep: number)
	local beast = ctx.Beasts.get(beastId)
	if beast == nil then
		return
	end
	local first = Meters.count(session) == 0
	Meters.add(session, beast, sleep)
	Cage.reslot(session)
	if first then
		Ending.began(session)
	end
	Ending.took(session, beastId)
	if first then
		tripStarted:Fire(session)
	end
	beastLoaded:Fire(session, beastId)
end

-- How many more beasts the player of `session` has room for: none in the escape window.
local function freeSlots(session: Session): number
	return if Escape.isOpen(session) then 0 else Cage.slotsOf(session) - Meters.count(session)
end

-- The beast `beastId` woke up in the arms of `session`: it gets away, awake, beside their way.
-- A beast that was no longer Carried leaves the arms without an escape.
local function escape(session: Session, beastId: string)
	local place = Escape.placeOf(session)
	if not Meters.remove(session, beastId) or not Release.letGo(session, beastId, nil, place) then
		return
	end
	Ending.escaped(session, beastId, place)
	beastEscaped:Fire(session, beastId)
	endIfEmpty(session, "lost")
end

-- What the bars and the place of the player of `session` mean at this check: what woke up gets away,
-- and what is home goes into the pen.
local function checkSession(session: Session)
	local position = ctx.Movement.positionOf(session)
	Release.saw(session, position)
	Escape.check(session)
	local awake = Meters.update(session)
	if not Escape.isInArms(session) then
		Cage.check(session, awake)
	elseif #awake > 0 and not Escape.onEmpty(session) then
		for _, beastId in awake do
			escape(session, beastId)
		end
		Ending.explain(session)
	end
	-- This check may run before the one of Movement that puts back who jumped into the zone (D125).
	local stays = Cage.spent(session)
		or Escape.isOpen(session)
		or not ctx.Movement.hasWalked(session)
	Delivery.check(session, if stays then nil else position)
end

-- Counts a session whose check threw, and warns about it once per session: the check runs again in
-- CHECK_SECONDS and may throw the same.
local function checkFailed(session: Session, failure: string)
	Log.count(SCOPE, "check_failed")
	if not failing[session] then
		failing[session] = true
		Log.warn(SCOPE, `the check of user {session.userId} failed: {failure}`)
	end
end

-- The one loop of the module: captures and Calm moves every frame; the rest a few times per second.
-- A bar that reached 0 gets away before a Calm completes on it. A session that throws is skipped:
-- the trips of the others go on.
local function check()
	Capture.check()
	Calm.watch()
	local now = ctx.deps.clock()
	if now - lastCheck < CHECK_SECONDS then
		return
	end
	lastCheck = now
	debug.profilebegin(SCOPE)
	for session in sessions do
		local failure = Failure.of(function()
			checkSession(session)
		end)
		if failure then
			checkFailed(session, failure)
		end
	end
	Calm.check()
	debug.profileend()
end

-- A hazard takes from every bar of whoever hits it with cargo and no window open, and tells them.
local function bumped(session: Session, kind: TripTypes.Hazard)
	if Meters.count(session) == 0 or Escape.isOpen(session) then
		return
	end
	local reduction = if Cage.isOut(session) then ctx.Upgrades.effect(session, "Suspension") else 0
	local guards: Context.GuardsService? = ctx.Guards -- A spec may boot without the mothers.
	local isChased = guards ~= nil and guards.isAfter(session)
	local loss = HazardRules.loss(kind, ctx.Movement.isSprinting(session), reduction, isChased)
	-- A mother makes it sleep worse, but never wakes it up.
	Meters.bump(session, loss, if kind == "guard" then Config.ProtectedSleep else 0)
	Ending.bumped(session, kind, loss)
	ctx.deps.net.sendNotice(session.player, { kind = "bump", hazard = kind } :: TripTypes.Notice)
end

-- Leaves what `session` carries, loose, where its player is or where its escape window opened, and
-- ends that trip as lost. The player cannot catch it again. An awake beast runs, unless the player
-- left; from a broken cart it counts as an escape. With a character `replaced`, the player is where
-- they were last seen: the new one is already somewhere else. A cart that throws does not keep the
-- cargo in it: its failure goes on once all of it is let go.
local function dropAll(session: Session, cause: "broken" | "died" | "replaced" | "left")
	local sleeps = Meters.sleeps(session, cause == "left")
	local cageFailure = Failure.of(function()
		Cage.forget(session)
	end)
	local place, dropped = Escape.placeOf(session), false
	if cause == "replaced" then
		place = place or Release.lastSeen(session)
	end
	for _, beastId in Meters.clear(session) do
		if Release.letGo(session, beastId, sleeps[beastId], place) then
			dropped = true
			if cause == "broken" and sleeps[beastId] == nil then
				Ending.escaped(session, beastId, place)
				beastEscaped:Fire(session, beastId)
			end
		end
	end
	Escape.ended(session)
	if dropped then
		endIfEmpty(session, "lost")
	end
	if cageFailure then
		error(cageFailure, 0)
	end
end

-- The player of `session` died, or has a new character without having died: their Calm and their
-- capture end without spending, and their cargo stays where they fell; an awake beast of their cart
-- runs (spec, «Bestias sueltas»). A Calm that throws does not keep the cargo in their arms.
local function died(session: Session, isReplaced: boolean)
	local calmFailure = Failure.of(function()
		Calm.drop(session)
	end)
	Capture.forget(session)
	dropAll(session, if isReplaced then "replaced" else "died")
	if calmFailure then
		error(calmFailure, 0)
	end
end

-- The player of `session` leaves, and what they carry stays behind. The check loop lets go of them
-- first, and everything about them is forgotten even if a step throws. The first failure then goes
-- on to the trove, which counts it.
local function left(session: Session)
	sessions[session], failing[session] = nil, nil
	local calmFailure = Failure.of(function()
		Calm.forget(session)
	end)
	local dropFailure = Failure.of(function()
		dropAll(session, "left")
	end)
	Escape.ended(session)
	Delivery.forget(session)
	Ending.forget(session)
	Meters.forget(session)
	Capture.forget(session)
	Release.forget(session)
	local failure = calmFailure or dropFailure
	if failure then
		error(failure, 0)
	end
end

-- Follows `session`: what it carries stays behind, loose, when the player dies or leaves. How it
-- goes is settled first, so that it goes even if a step after that throws.
local function track(session: Session)
	sessions[session] = true
	session.trove:Add(function()
		left(session)
	end)
	Meters.track(session)
	Calm.track(session)
	Deaths.watch(session, ctx.deps.humanoidEvents, died)
end

-- Stores dependencies and creates state. Must not yield.
function Trip.init(context: ServerContext)
	ctx = context
	Release.init(context)
	Escape.init(context, { opened = Calm.release })
	Meters.init(context)
	Ending.init(context)
	Help.init(context)
	Cage.init(context)
	Calm.init(context)
	Capture.init(context, { freeSlots = freeSlots, loaded = loaded })
	Delivery.init(context, {
		delivered = function(session: Session, beastId: string)
			beastDelivered:Fire(session, beastId)
		end,
		finished = function(session: Session)
			Cage.reslot(session)
			endIfEmpty(session, "delivered")
		end,
	})
end

-- Registers the actions, follows the sessions, the hazards and the upgrades, and starts the check
-- loop. A session gets every Calm charge its Calm Kit allows once its profile is loaded.
function Trip.start()
	lastCheck = ctx.deps.clock()
	ctx.NetRouter.handle("CaptureStart", Capture.start)
	ctx.NetRouter.handle("CaptureFinish", Capture.finish)
	ctx.NetRouter.handle("CaptureCancel", Capture.cancel)
	ctx.NetRouter.handle("CalmStart", Calm.start)
	ctx.NetRouter.handle("CalmCancel", Calm.cancel)
	ctx.NetRouter.handle("ResolveFullPen", Delivery.resolve)
	ctx.NetRouter.handle("SecondChanceRequest", Escape.request)
	ctx.NetRouter.handle("SecondChanceDecline", Escape.decline)
	connections:Add(ctx.PlayerSession.observe(track))
	connections:Connect(ctx.PlayerSession.SessionReady, Calm.refill)
	connections:Connect(ctx.Upgrades.UpgradeBought, Calm.upgraded)
	connections:Connect(ctx.Hazards.Bumped, bumped)
	local rebirth: Context.RebirthService? = ctx.Rebirth
	if rebirth then
		connections:Connect(rebirth.Rebirthed, Calm.reborn)
	end
	local carts: Context.CartsService? = ctx.Carts
	if carts then
		connections:Connect(carts.CartBroke, function(session: Session)
			dropAll(session, "broken")
		end)
		connections:Connect(carts.CartChanged, Cage.reslot)
	end
	local shop: Context.ShopService? = ctx.Shop
	if shop then
		connections:Connect(shop.PromptClosed, Escape.promptClosed)
	end
	connections:Connect(ctx.deps.frame, check)
end

-- The ids of the beasts the player of `session` is carrying, in the order they were loaded.
function Trip.cargoOf(session: Session): { string }
	return Meters.ids(session)
end

-- How many beasts the player of `session` is carrying. Allocates nothing.
function Trip.countOf(session: Session): number
	return Meters.count(session)
end

-- Ends the trip of `session` as cancelled: what the player carries disappears, it is not left
-- loose. A cart whose cage is at 0, in the escape window, stays whole.
function Trip.cancel(session: Session)
	if Cage.spent(session) then
		Cage.leaveAt(session, Config.SecondChanceCage)
	end
	Cage.forget(session)
	local ids = Meters.clear(session)
	Release.vanish(ids)
	if #ids > 0 then
		endIfEmpty(session, "cancelled")
	end
end

-- How much the player of `session` carries and whether any of it is restless.
function Trip.loadOf(session: Session): TripTypes.Load
	return Cage.loadOf(session)
end

-- The sleep bar of each beast the player of `session` carries.
function Trip.metersOf(session: Session): { TripTypes.TripBeast }
	return Meters.views(session)
end

-- How many Calm charges the player of `session` has left.
function Trip.calmChargesOf(session: Session): number
	return Calm.chargesOf(session)
end

-- Brings the wild beast `beastId` home for the player of `session`, wherever both are: loads it as a
-- finished capture does and delivers it as walking into their own delivery zone does, so every
-- check and signal of both runs. Only DevTools calls it. Returns whether it went into the pen;
-- false, and nothing changes, for a player who carries, has the escape window open, has no room in
-- the pen or could not capture that beast.
function Trip.bringHome(session: Session, beastId: string): boolean
	local plot = ctx.World.plotOf(session)
	if plot == nil or session.state ~= "ready" or session.profile == nil then
		return false
	end
	if Meters.count(session) > 0 or Escape.isOpen(session) or Cage.spent(session) then
		return false
	end
	local hasRoom = ctx.Pen.countOf(session) < ctx.Pen.capacityOf(session)
	if not hasRoom or not Capture.bring(session, beastId) then
		return false
	end
	local home = WorldLayout.plot(plot).delivery.center
	Delivery.check(session, Vector3.new(home.x, 0, home.z))
	local beast = ctx.Beasts.get(beastId)
	return beast ~= nil and beast.state == "Penned"
end

-- Whether somebody is capturing `beastId` now.
Trip.isCapturing = Capture.isHeld
-- Stops every sleep bar of `session`, also of what it loads later, while `cause` is on (Types/Trip).
Trip.hold = Holds.hold
-- Fills the Calm charges of `session`; false when they are all there already.
Trip.refillCalm = Calm.top
-- The escape window and the protection of the tutorial: Types/Trip says what each one does.
Trip.setEscapeProtection = Escape.protect
Trip.holdsCage = Escape.onEmpty
Trip.isEscaping = Escape.isOpen
Trip.rescue = Escape.rescue

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TripService = Trip

return service
