--!strict
-- Trip: owns the trip of each player on foot. A beast is captured by holding next to it
-- (Capture), travels in the player's arms with its sleep bar falling (Meters) and goes into the
-- pen when the player walks into the delivery zone of their own plot, which also refills the Calm
-- charges (Calm). A beast whose bar reaches 0 gets away at once (decision D32); a player who dies
-- or leaves drops what they carry (Deaths); with the cart out it rides there (Cage, decision D77).
-- Distances are measured where the server has the player, and every bar on the clock the clients
-- share (decision D53).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local LooseRules = require(ReplicatedStorage.Shared.Rules.LooseRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Cage = require(script.Cage)
local Calm = require(script.Calm)
local Capture = require(script.Capture)
local Deaths = require(script.Deaths)
local Delivery = require(script.Delivery)
local Meters = require(script.Meters)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "Trip"
-- How often the server looks at the bars and at who walked into a delivery zone.
local CHECK_SECONDS = 0.2

local beastLoaded: Signal<Session, string> = Signal.new()
local beastDelivered: Signal<Session, string> = Signal.new()
local beastEscaped: Signal<Session, string> = Signal.new()
local tripStarted: Signal<Session> = Signal.new()
local tripEnded: Signal<Session, TripTypes.EndReason> = Signal.new()

local Trip = {}

Trip.name = "Trip"

-- Fires when a beast goes into a player's arms, with the session and the beast's id.
Trip.BeastLoaded = beastLoaded
-- Fires when a beast goes from a player's arms into that player's pen.
Trip.BeastDelivered = beastDelivered
-- Fires when a carried beast wakes up and gets away from a player.
Trip.BeastEscaped = beastEscaped
-- Fires when a player who carried nothing loads a beast, and when that trip ends, with why.
Trip.TripStarted = tripStarted
Trip.TripEnded = tripEnded

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The open sessions, which the check loop goes over.
local sessions: { [Session]: true } = {}
-- Where each session's player was at the last check, for when the character is gone.
local lastSeen: { [Session]: Vector3 } = {}
local lastCheck = 0
-- On which side of whoever loses it the next beast lands: they take turns, so that the awake ones
-- of a broken cart land apart.
local nextSide = 1
-- Where an awake one may land, from the seed of the server.
local ground: LooseRules.Ground

-- Ends the trip of `session` with `reason` once nothing is left in the player's arms.
local function endIfEmpty(session: Session, reason: TripTypes.EndReason)
	if Meters.count(session) == 0 then
		tripEnded:Fire(session, reason)
	end
end

-- Where a beast the player of `session` lets go lands: at the player, where the player was last
-- seen, or where the beast was.
local function dropPoint(session: Session, beastId: string): Vector3
	local position = ctx.Movement.positionOf(session) or lastSeen[session]
	local beast = ctx.Beasts.get(beastId)
	return position or (if beast then beast.position else Vector3.zero)
end

-- Where a beast that gets away awake from the player of `session`, at `at`, lands and how it
-- runs off: out of the player's way and of the rocks, or from `at` to anywhere without a character.
local function flightOf(session: Session, at: Vector3): (Vector3, Beast.Flight)
	local facing = ctx.Movement.facingOf(session)
	if facing == nil then
		return at, {}
	end
	local from, ahead = { x = at.X, z = at.Z }, { x = facing.X, z = facing.Z }
	local land, away = LooseRules.escape(from, ahead, nextSide, ground)
	nextSide = -nextSide
	local flight: Beast.Flight = { facing = facing, away = Vector3.new(away.x, 0, away.z) }
	return Vector3.new(land.x, at.Y, land.z), flight
end

-- Lets `beastId` go from the arms of `session`: asleep where the player is, or awake beside their
-- way. Returns false, and counts it, when Beasts refuses: the beast was no longer Carried.
local function letGo(session: Session, beastId: string, awake: boolean): boolean
	local at: Vector3, flight: Beast.Flight? = dropPoint(session, beastId), nil
	if awake then
		at, flight = flightOf(session, at)
	end
	if ctx.Beasts.release(beastId, at, session.userId, flight) then
		return true
	end
	Log.count(SCOPE, "release_failed")
	return false
end

-- Puts a beast Capture loaded into the arms of the player of `session`. One that was loose comes
-- back half awake.
local function loaded(session: Session, beastId: string, wasLoose: boolean)
	local beast = ctx.Beasts.get(beastId)
	if beast == nil then
		return
	end
	local first = Meters.count(session) == 0
	local sleep = if wasLoose then Config.LooseSleep else Config.SleepMax
	Meters.add(session, beastId, beast.species, sleep)
	Cage.reslot(session)
	if first then
		tripStarted:Fire(session)
	end
	beastLoaded:Fire(session, beastId)
end

-- How many more beasts the player of `session` has room for.
local function freeSlots(session: Session): number
	return Cage.slotsOf(session) - Meters.count(session)
end

-- The beast `beastId` woke up in the arms of `session`: it gets away, awake, beside their way.
-- A beast that was no longer Carried leaves the arms without an escape.
local function escape(session: Session, beastId: string)
	if not Meters.remove(session, beastId) or not letGo(session, beastId, true) then
		return
	end
	beastEscaped:Fire(session, beastId)
	endIfEmpty(session, "lost")
end

-- The one loop of the module: captures and Calm moves every frame; bars, zones and Calm
-- completions a few times per second.
-- A bar that reached 0 gets away before a Calm completes on it.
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
		local position = ctx.Movement.positionOf(session)
		lastSeen[session] = position or lastSeen[session]
		local awake = Meters.update(session)
		if Cage.isOut(session) then
			Cage.check(session, awake)
		else
			for _, beastId in awake do
				escape(session, beastId)
			end
		end
		Delivery.check(session, if Cage.spent(session) then nil else position)
	end
	Calm.check()
	debug.profileend()
end

-- A hazard takes from every bar of whoever ran into it with cargo, and tells that player.
local function bumped(session: Session, kind: TripTypes.Hazard)
	if Meters.count(session) == 0 then
		return
	end
	local reduction = if Cage.isOut(session) then ctx.Upgrades.effect(session, "Suspension") else 0
	Meters.bump(session, HazardRules.loss(kind, ctx.Movement.isSprinting(session), reduction))
	local notice: TripTypes.Notice = { kind = "bump", hazard = kind }
	ctx.deps.net.sendNotice(session.player, notice)
end

-- Leaves what `session` carries where its player is, loose, and ends that trip as lost. The
-- player cannot catch it again. With `wakeful`, an awake beast runs (a broken cart); otherwise all
-- of it sleeps (a death or a player who leaves).
local function dropAll(session: Session, wakeful: boolean)
	local awake: { [string]: boolean } = {}
	for _, beastId in Meters.ids(session) do
		awake[beastId] = wakeful and Meters.isAwake(session, beastId)
	end
	Cage.forget(session)
	local dropped = false
	for _, beastId in Meters.clear(session) do
		dropped = letGo(session, beastId, awake[beastId]) or dropped
	end
	if dropped then
		tripEnded:Fire(session, "lost")
	end
end

-- The player of `session` died: their Calm and their capture end without spending, and their
-- cargo stays where they fell; an awake beast of their cart runs (spec, «Bestias sueltas»).
local function died(session: Session)
	Calm.drop(session)
	Capture.forget(session)
	dropAll(session, true)
end

-- Follows `session`: what it carries stays behind, loose and asleep, when the player dies or
-- leaves.
local function track(session: Session)
	sessions[session] = true
	Meters.track(session)
	Calm.track(session)
	Deaths.watch(session, ctx.deps.humanoidEvents, died)
	session.trove:Add(function()
		Calm.forget(session)
		Delivery.forget(session)
		dropAll(session, false)
		Meters.forget(session)
		Capture.forget(session)
		sessions[session] = nil
		lastSeen[session] = nil
	end)
end

-- A Calm Kit bought gives its player one more charge at once (decision D65).
local function upgraded(session: Session, name: Economy.UpgradeName)
	if name == "CalmKit" then
		Calm.grant(session)
	end
end

-- Stores dependencies and creates state. Must not yield.
function Trip.init(context: ServerContext)
	ctx = context
	ground = LooseRules.ground(SpawnRules.seedOf(context.deps))
	Meters.init(context)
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
	connections:Add(ctx.PlayerSession.observe(track))
	connections:Connect(ctx.PlayerSession.SessionReady, Calm.refill)
	connections:Connect(ctx.Upgrades.UpgradeBought, upgraded)
	connections:Connect(ctx.Hazards.Bumped, bumped)
	-- A rebirth takes the Calm Kit back to 0: the charges go to what level 0 gives (D73). A Calm
	-- the player had in progress, helping someone, ends without spending, so it does not take a
	-- charge of the new ones. A spec that boots without Rebirth has no rebirths.
	local rebirth: Context.RebirthService? = ctx.Rebirth
	if rebirth then
		connections:Connect(rebirth.Rebirthed, function(session: Session)
			Calm.cancel(session, {})
			Calm.refill(session)
		end)
	end
	local carts: Context.CartsService? = ctx.Carts
	if carts then
		connections:Connect(carts.CartBroke, function(session: Session)
			dropAll(session, true)
		end)
		connections:Connect(carts.CartChanged, Cage.reslot)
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
-- loose.
function Trip.cancel(session: Session)
	Cage.forget(session)
	local ids = Meters.clear(session)
	for _, beastId in ids do
		ctx.Beasts.apply(beastId, "Cancelled")
	end
	if #ids > 0 then
		tripEnded:Fire(session, "cancelled")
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

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TripService = Trip

return service
