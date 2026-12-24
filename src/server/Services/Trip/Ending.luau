--!strict
-- Ending: how each trip went, for the one sentence its player reads when it ends (spec 007, J2): what
-- woke up a beast that got away, with the Speed that comforts them; one that got home just in time, with
-- its coins; and one that a Calm saved. What it knows of a trip goes with the trip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.TripEnd)
local TripEndRules = require(ReplicatedStorage.Shared.Rules.TripEndRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Meters = require(script.Parent.Meters)

type Session = Context.Session

-- One trip: what the hazards took, where each beast was taken, whether one woke up since the player was
-- last told, whether that one was well on its way home, and whether a close call was already paid.
type Trace = {
	tally: TripEndRules.Tally,
	from: { [string]: Vector3 },
	isLost: boolean,
	gotFar: boolean,
	wasClose: boolean,
}

-- The beast that would wake up first of those a player brings in, and in how long.
export type Close = { read beastId: string, read seconds: number }

local Ending = {}

local ctx: Context.ServerContext
-- The trip each session is on. No other module writes it.
local traces: { [Session]: Trace } = {}
-- When each session was last comforted.
local comforted: { [Session]: number } = {}

local function tell(session: Session, notice: TripTypes.Notice)
	ctx.deps.net.sendNotice(session.player, notice)
end

-- Stores the context. Must not yield.
function Ending.init(context: Context.ServerContext)
	ctx = context
end

-- The player of `session`, who carried nothing, took a beast: their trip begins.
function Ending.began(session: Session)
	traces[session] = { tally = {}, from = {}, isLost = false, gotFar = false, wasClose = false }
end

-- The player of `session` took `beastId` where they stand.
function Ending.took(session: Session, beastId: string)
	local trace = traces[session]
	if trace then
		trace.from[beastId] = ctx.Movement.positionOf(session)
	end
end

-- A `hazard` took `points` from the bars of `session`.
function Ending.bumped(session: Session, hazard: TripTypes.Hazard, points: number)
	local trace = traces[session]
	if trace then
		TripEndRules.note(trace.tally, hazard, points)
	end
end

-- `beastId` got away, awake, from the player of `session`, at `place` or, without one, where they are.
function Ending.escaped(session: Session, beastId: string, place: Vector3?)
	local trace = traces[session]
	if trace == nil then
		return
	end
	trace.isLost = true
	local from, at = trace.from[beastId], place or ctx.Movement.positionOf(session)
	local plot = ctx.World.plotOf(session)
	if from and at and plot then
		local home = WorldLayout.plot(plot).delivery.center
		local start, stop = { x = from.X, z = from.Z }, { x = at.X, z = at.Z }
		trace.gotFar = trace.gotFar or TripEndRules.gotFar(start, stop, home)
	end
end

-- Gives the player of `session` the Speed that comforts them and returns how much: none in the tutorial,
-- nor twice in ComfortAgainSeconds.
local function comfort(session: Session): number
	local profile = session.profile
	if profile == nil or profile.tutorialStep < TutorialRules.STEPS then
		return 0
	end
	local now, last = ctx.deps.clock(), comforted[session]
	local treadmill: Context.TreadmillService? = ctx.Treadmill
	if treadmill == nil or (last and now - last < Config.ComfortAgainSeconds) then
		return 0
	end
	comforted[session] = now
	local speed = TripEndRules.comfort(treadmill.levelOf(session))
	treadmill.addSpeed(session, speed)
	return speed
end

-- Tells the player of `session` why what woke up since the last time did, once for all of it.
function Ending.explain(session: Session)
	local trace = traces[session]
	if trace == nil or not trace.isLost then
		return
	end
	trace.isLost = false
	local cause, count = TripEndRules.causeOf(trace.tally)
	local speed = if trace.gotFar then comfort(session) else 0
	trace.gotFar = false
	tell(session, { kind = "lost", cause = cause, count = count, speed = speed })
end

-- The beast of `session` that wakes up first, if it is about to and the trip has not paid one yet.
function Ending.closest(session: Session): Close?
	local trace = traces[session]
	if trace == nil or trace.wasClose then
		return nil
	end
	local beastId, seconds = Meters.nextAwake(session)
	return if beastId and TripEndRules.isClose(seconds)
		then { beastId = beastId, seconds = seconds }
		else nil
end

-- `close` is in the pen of `session` now: pays it and tells its player.
function Ending.arrived(session: Session, close: Close)
	local trace, beast = traces[session], ctx.Beasts.get(close.beastId)
	if trace == nil or beast == nil then
		return
	end
	trace.wasClose = true
	local coins = TripEndRules.closeCoins({
		species = beast.species,
		mutation = beast.mutation,
		size = beast.size,
	})
	local paid = ctx.Wallet.change(session, coins, "close")
	tell(session, {
		kind = "close",
		seconds = math.floor(close.seconds),
		coins = if paid.ok then coins else 0,
	})
end

-- A Calm of `helper` is about to raise the lowest bar of `target`: tells both if it was the last moment.
function Ending.calmed(helper: Session, target: Session)
	if not TripEndRules.isClose(Meters.lowestLeft(target)) then
		return
	end
	tell(target, { kind = "saved" })
	if helper ~= target then
		tell(helper, { kind = "saved" })
	end
end

-- The trip of `session` is over: whoever lost what was left of it hears why.
function Ending.ended(session: Session)
	Ending.explain(session)
	traces[session] = nil
end

-- Forgets the player of `session`, who is leaving.
function Ending.forget(session: Session)
	traces[session], comforted[session] = nil, nil
end

return Ending
