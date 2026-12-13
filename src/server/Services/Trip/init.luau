--!strict
-- Trip: owns the trip of each player on foot. A beast is captured by holding next to it
-- (Capture), travels in the player's arms with its sleep bar falling (Meters) and goes into the
-- pen when the player walks into the delivery zone of their own plot, which also refills the Calm
-- charges (Calm). A beast whose bar reaches 0 gets away at once (decision D32); a player who dies
-- or leaves drops what they carry (Deaths). Distances are measured where the server has the
-- player, and every bar on the clock the clients share (decision D53).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Calm = require(script.Calm)
local Capture = require(script.Capture)
local Deaths = require(script.Deaths)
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

-- Tells the client of `session` what its pen holds, a copy of each entry.
local function publishPen(session: Session)
	local profile = session.profile
	if profile == nil then
		return
	end
	local pen = {}
	for _, entry in profile.beasts do
		table.insert(pen, table.clone(entry))
	end
	ctx.PlayerStateSync.set(session, "pen", pen)
end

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

-- Lets `beastId` go from the arms of `session`, awake or asleep. Returns false, and counts it,
-- when Beasts refuses: the beast was no longer Carried.
local function letGo(session: Session, beastId: string, awake: boolean): boolean
	if ctx.Beasts.release(beastId, dropPoint(session, beastId), session.userId, awake) then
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
	if first then
		tripStarted:Fire(session)
	end
	beastLoaded:Fire(session, beastId)
end

-- How many more beasts the player of `session` has room for.
local function freeSlots(session: Session): number
	return Config.ArmSlots - Meters.count(session)
end

-- The beast `beastId` woke up in the arms of `session`: it gets away, awake, where the player is.
-- A beast that was no longer Carried leaves the arms without an escape.
local function escape(session: Session, beastId: string)
	if not Meters.remove(session, beastId) or not letGo(session, beastId, true) then
		return
	end
	beastEscaped:Fire(session, beastId)
	endIfEmpty(session, "lost")
end

-- Moves what `session` carries into its pen. A beast the pen cannot take because it was no longer
-- Carried leaves the arms too, and is counted.
local function deliver(session: Session)
	local profile = session.profile
	if profile == nil or Meters.count(session) == 0 then
		return
	end
	local deliveredIds = {}
	for _, beastId in Meters.ids(session) do
		local beast = ctx.Beasts.get(beastId)
		Meters.remove(session, beastId)
		if beast and ctx.Beasts.apply(beastId, "Delivered") then
			table.insert(profile.beasts, { species = beast.species, mutation = beast.mutation })
			table.insert(deliveredIds, beastId)
		else
			Log.count(SCOPE, "deliver_failed")
		end
	end
	if #deliveredIds == 0 then
		return
	end
	publishPen(session)
	if not ctx.Persistence.saveNow(session) then
		Log.count(SCOPE, "save_failed")
	end
	for _, beastId in deliveredIds do
		beastDelivered:Fire(session, beastId)
	end
	endIfEmpty(session, "delivered")
end

-- Holds the bars of `session` in the player's own delivery zone, and delivers there.
local function checkZone(session: Session, position: Vector3?)
	local inside = position ~= nil
		and session.profile ~= nil
		and ctx.World.isInDeliveryZone(session, position)
	Meters.setZone(session, inside)
	if inside then
		Calm.refill(session)
		deliver(session)
	end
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
		for _, beastId in Meters.update(session) do
			escape(session, beastId)
		end
		checkZone(session, position)
	end
	Calm.check()
	debug.profileend()
end

-- A hazard takes from every bar of whoever ran into it with cargo, and tells that player.
local function bumped(session: Session, kind: TripTypes.Hazard)
	if Meters.count(session) == 0 then
		return
	end
	Meters.bump(session, HazardRules.loss(kind, ctx.Movement.isSprinting(session), 0))
	local notice: TripTypes.Notice = { kind = "bump", hazard = kind }
	ctx.deps.net.sendNotice(session.player, notice)
end

-- Leaves what `session` carries where its player is, loose and asleep, and ends that trip as
-- lost. The player cannot catch it again.
local function dropAll(session: Session)
	local dropped = false
	for _, beastId in Meters.clear(session) do
		dropped = letGo(session, beastId, false) or dropped
	end
	if dropped then
		tripEnded:Fire(session, "lost")
	end
end

-- The player of `session` died: their Calm and their capture end without spending, and their
-- cargo stays where they fell.
local function died(session: Session)
	Calm.drop(session)
	Capture.forget(session)
	dropAll(session)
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
		dropAll(session)
		Meters.forget(session)
		Capture.forget(session)
		sessions[session] = nil
		lastSeen[session] = nil
	end)
end

-- Stores dependencies and creates state. Must not yield.
function Trip.init(context: ServerContext)
	ctx = context
	Meters.init(context)
	Calm.init(context)
	Capture.init(context, { freeSlots = freeSlots, loaded = loaded })
end

-- Registers the actions, follows the sessions and the hazards, and starts the check loop.
function Trip.start()
	lastCheck = ctx.deps.clock()
	ctx.NetRouter.handle("CaptureStart", Capture.start)
	ctx.NetRouter.handle("CaptureFinish", Capture.finish)
	ctx.NetRouter.handle("CaptureCancel", Capture.cancel)
	ctx.NetRouter.handle("CalmStart", Calm.start)
	ctx.NetRouter.handle("CalmCancel", Calm.cancel)
	connections:Add(ctx.PlayerSession.observe(track))
	connections:Connect(ctx.Hazards.Bumped, bumped)
	connections:Connect(ctx.deps.frame, check)
end

-- The ids of the beasts the player of `session` is carrying, in the order they were loaded.
function Trip.cargoOf(session: Session): { string }
	return Meters.ids(session)
end

-- Ends the trip of `session` as cancelled: what the player carries disappears, it is not left
-- loose.
function Trip.cancel(session: Session)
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
	return Meters.load(session)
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
