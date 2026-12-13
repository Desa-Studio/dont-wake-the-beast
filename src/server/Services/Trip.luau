--!strict
-- Trip: owns what each player is carrying. A beast is captured by holding next to it, travels in
-- the player's arms and goes into the pen when the player walks into the delivery zone of their
-- own plot. Every distance is measured from where the server has the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local CaptureRules = require(ReplicatedStorage.Shared.Rules.CaptureRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

-- A capture a player started and has not finished yet.
type Pending = { beastId: string, startedAt: number }

-- How often the server looks at who walked away from a capture or into a delivery zone.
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
-- What each session carries and the capture each has in progress. No other module writes them.
local cargos: { [Session]: { string } } = {}
local pendings: { [Session]: Pending } = {}
local lastCheck = 0

-- Why the player of `session` cannot capture `beastId` right now, or nil when they can.
local function refusal(session: Session, beastId: string): string?
	local beast = ctx.Beasts.get(beastId)
	local position = ctx.Movement.positionOf(session)
	if beast == nil or position == nil then
		return "not_available"
	end
	local allowed, code = CaptureRules.canCapture({
		distance = (position - beast.position).Magnitude,
		freeSlots = Config.ArmSlots - #cargos[session],
		state = beast.state,
		noticedUntil = nil,
		now = ctx.deps.clock(),
		lostByMe = false,
	})
	return if allowed then nil else code or "not_available"
end

-- Tells the client of `session` what it carries and what its pen holds.
local function publish(session: Session)
	ctx.PlayerStateSync.set(session, "cargo", table.clone(cargos[session]))
	local profile = session.profile
	if profile then
		ctx.PlayerStateSync.set(session, "pen", table.clone(profile.beasts))
	end
end

local function captureStart(session: Session, args: ActionArgs): ActionResult
	local code = refusal(session, args.beastId)
	if code then
		return Result.fail(code)
	end
	pendings[session] = { beastId = args.beastId, startedAt = ctx.deps.clock() }
	return Result.ok(true)
end

local function captureFinish(session: Session, args: ActionArgs): ActionResult
	local pending = pendings[session]
	if pending == nil or pending.beastId ~= args.beastId then
		return Result.fail("no_capture")
	end
	local beast = ctx.Beasts.get(pending.beastId)
	local held = ctx.deps.clock() - pending.startedAt
	if beast and held < CaptureRules.holdSeconds(beast.state) then
		-- The capture goes on: the client may ask again once the hold is complete.
		return Result.fail("too_soon")
	end
	pendings[session] = nil
	local code = refusal(session, pending.beastId)
	-- A sleeping beast is captured; one that somebody lost is caught again.
	local event: Beast.Event = if beast and beast.state == "Loose" then "Caught" else "Captured"
	if code or not ctx.Beasts.apply(pending.beastId, event) then
		return Result.fail(code or "not_available")
	end
	-- Every client draws the beast in the arms of whoever this names; leaving Carried clears it.
	ctx.Beasts.setCarrier(pending.beastId, session.userId)
	table.insert(cargos[session], pending.beastId)
	publish(session)
	beastLoaded:Fire(session, pending.beastId)
	return Result.ok(true)
end

local function captureCancel(session: Session, _args: ActionArgs): ActionResult
	pendings[session] = nil
	return Result.ok(true)
end

-- Drops the capture of `session` if the player walked out of reach of the beast.
local function checkPending(session: Session, pending: Pending)
	local beast = ctx.Beasts.get(pending.beastId)
	local position = ctx.Movement.positionOf(session)
	local inReach = beast ~= nil
		and position ~= nil
		and (position - beast.position).Magnitude <= Config.CaptureDistance
	if not inReach then
		pendings[session] = nil
	end
end

-- Moves what `session` carries into its pen if the player is in the delivery zone of their plot.
local function checkDelivery(session: Session, cargo: { string })
	local position = ctx.Movement.positionOf(session)
	local profile = session.profile
	if #cargo == 0 or position == nil or profile == nil then
		return
	end
	if not ctx.World.isInDeliveryZone(session, position) then
		return
	end
	local deliveredIds = {}
	for _, beastId in cargo do
		local beast = ctx.Beasts.get(beastId)
		if beast and ctx.Beasts.apply(beastId, "Delivered") then
			table.insert(profile.beasts, { species = beast.species, mutation = beast.mutation })
			table.insert(deliveredIds, beastId)
		end
	end
	table.clear(cargo)
	publish(session)
	ctx.Persistence.saveNow(session)
	for _, beastId in deliveredIds do
		beastDelivered:Fire(session, beastId)
	end
end

-- The one loop of the module: a few times per second, over the players who are doing something.
local function check()
	local now = ctx.deps.clock()
	if now - lastCheck < CHECK_SECONDS then
		return
	end
	lastCheck = now
	for session, pending in pendings do
		checkPending(session, pending)
	end
	for session, cargo in cargos do
		checkDelivery(session, cargo)
	end
end

-- Follows `session`: what it carries stays behind, loose, when the player leaves.
local function track(session: Session)
	cargos[session] = {}
	session.trove:Add(function()
		local position = ctx.Movement.positionOf(session)
		for _, beastId in cargos[session] do
			if position then
				ctx.Beasts.moveTo(beastId, position)
			end
			ctx.Beasts.apply(beastId, "Escaped")
		end
		cargos[session] = nil
		pendings[session] = nil
	end)
end

-- Stores dependencies and creates state. Must not yield.
function Trip.init(context: ServerContext)
	ctx = context
end

-- Registers the capture actions, follows the sessions and starts the check loop.
function Trip.start()
	ctx.NetRouter.handle("CaptureStart", captureStart)
	ctx.NetRouter.handle("CaptureFinish", captureFinish)
	ctx.NetRouter.handle("CaptureCancel", captureCancel)
	connections:Add(ctx.PlayerSession.observe(track))
	connections:Connect(ctx.deps.frame, check)
end

-- The ids of the beasts the player of `session` is carrying, in the order they were loaded.
function Trip.cargoOf(session: Session): { string }
	local cargo = cargos[session]
	return if cargo then table.clone(cargo) else {}
end

-- Ends the trip of `session` as cancelled. Stub: R001-T027 ends it.
function Trip.cancel(_session: Session) end

-- How much the player of `session` carries and whether any of it is restless. Stub: R001-T027
-- weighs the cargo.
function Trip.loadOf(_session: Session): TripTypes.Load
	return { weight = 0, restless = false }
end

-- The sleep bar of each beast the player of `session` carries. Stub: R001-T027 keeps the bars.
function Trip.metersOf(_session: Session): { TripTypes.TripBeast }
	return {}
end

-- How many Calm charges the player of `session` has left. Stub: R001-T027 spends them.
function Trip.calmChargesOf(_session: Session): number
	return Config.CalmCharges
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TripService = Trip

return service
