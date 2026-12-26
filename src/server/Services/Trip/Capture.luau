--!strict
-- Capture: the capture each player has in progress. A beast is captured by holding next to it;
-- the hold is timed on the server and every distance is measured from where the server has the
-- player. What happens once a beast is loaded is Trip's: it arrives through `Hooks.loaded`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CaptureRules = require(ReplicatedStorage.Shared.Rules.CaptureRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Acts = require(script.Parent.Acts)
local Deaths = require(script.Parent.Deaths)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ServerContext = Context.ServerContext
type Session = Context.Session

-- What Capture asks of Trip: how much room a player has left and what to do with a loaded beast.
export type Hooks = {
	read freeSlots: (session: Session) -> number,
	read loaded: (session: Session, beastId: string, sleep: number) -> (),
}

-- A capture a player started and has not finished yet, and the state the beast was in then. `reach` is how far
-- from it they may be: who asked for it on the run has a moment to get there.
type Pending = { beastId: string, state: Beast.State, startedAt: number, reach: number }

local Capture = {}

local ctx: ServerContext
local hooks: Hooks
-- The capture each session has in progress. No other module writes it.
local pendings: { [Session]: Pending } = {}

-- Forgets the capture `session` has in progress, if any.
local function drop(session: Session)
	pendings[session] = nil
	Acts.stop(session, "capture")
end

-- How far `a` is from `b` on the ground: the height of a player's chest does not count.
local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Whether the biome `beast` comes from is closed to the player of `session`: they cannot capture
-- it, wherever it is now (decision D78). A stray counts as one of the biome it wandered into (spec
-- 007, J1). A spec that boots Trip without Biomes closes none.
local function isLocked(session: Session, beast: Beast.Record): boolean
	local biomes: Context.BiomesService? = ctx.Biomes
	local biome = beast.stray or BeastRegistry.get(beast.species).biome
	return biomes ~= nil and not biomes.isOpen(session, biome)
end

-- Whether `beast` was laid for another player alone (Beasts.layFor): their client does not show it, not even once
-- that one lost it.
local function isOthers(session: Session, beast: Beast.Record): boolean
	return beast.laidFor ~= nil and beast.laidFor ~= session.userId
end

-- Why the player of `session` cannot capture `beastId` right now from within `reach`, or nil when they can.
local function refusal(session: Session, beastId: string, reach: number): string?
	local beast = ctx.Beasts.get(beastId)
	local position = ctx.Movement.positionOf(session)
	if beast == nil or position == nil or Deaths.isDead(session) or isOthers(session, beast) then
		return "not_available"
	end
	if beast.state ~= "Gone" and isLocked(session, beast) then
		return "locked"
	end
	local allowed, code = CaptureRules.canCapture({
		distance = flatDistance(position, beast.position),
		reach = reach,
		freeSlots = hooks.freeSlots(session),
		state = beast.state,
		noticedUntil = ctx.Beasts.noticedUntil(beastId, session.userId),
		now = ctx.deps.clock(),
		lostByMe = beast.lostBy == session.userId,
	})
	return if allowed then nil else code or "not_available"
end

-- From how far the player of `session` may ask for `beast` when the server does not have them beside it: they
-- may be there on their screen, which is ahead while they run. Not from under the map, or over it.
local function runningReach(session: Session, beast: Beast.Record): number
	local position = ctx.Movement.positionOf(session)
	local reach = CaptureRules.askReach(ctx.Movement.walkSpeedOf(session))
	local isNear = position ~= nil and (position - beast.position).Magnitude <= reach
	return if isNear then reach else Config.CaptureDistance
end

-- Moves `beastId`, which is `state` in the world, into the arms of the player of `session` and tells
-- Trip, with what its bar holds. Returns false, and changes nothing, when Beasts refuses.
local function load(session: Session, beastId: string, state: Beast.State): boolean
	-- A sleeping beast is captured; one that somebody lost is caught again.
	local wasLoose, beast = state == "Loose", ctx.Beasts.get(beastId)
	local kept = if beast then beast.sleep else nil
	if not ctx.Beasts.apply(beastId, if wasLoose then "Caught" else "Captured") then
		return false
	end
	-- Every client draws the beast in the arms of whoever this names; leaving Carried clears it.
	ctx.Beasts.setCarrier(beastId, session.userId)
	hooks.loaded(session, beastId, if wasLoose then kept or Config.LooseSleep else Config.SleepMax)
	return true
end

-- Stores the context and what Trip does with a loaded beast. Must not yield.
function Capture.init(context: ServerContext, tripHooks: Hooks)
	ctx = context
	hooks = tripHooks
end

-- The action CaptureStart: starts holding next to `args.beastId`.
function Capture.start(session: Session, args: ActionArgs): ActionResult
	local reach, beast = Config.CaptureDistance, ctx.Beasts.get(args.beastId)
	local code = refusal(session, args.beastId, reach)
	if code == "too_far" and beast then
		reach = runningReach(session, beast)
		code = refusal(session, args.beastId, reach)
	end
	if code or beast == nil then
		return Result.fail(code or "not_available")
	end
	pendings[session] = {
		beastId = args.beastId,
		state = beast.state,
		startedAt = ctx.deps.clock(),
		reach = reach,
	}
	Acts.start(session, "capture")
	return Result.ok(true)
end

-- The action CaptureFinish: loads the beast once the hold is complete.
function Capture.finish(session: Session, args: ActionArgs): ActionResult
	local pending = pendings[session]
	if pending == nil or pending.beastId ~= args.beastId then
		return Result.fail("no_capture")
	end
	-- A capture that can no longer succeed ends with why, before any wait: a beast somebody else
	-- got first, or one that disappeared, is not a hold that is too short.
	local code = refusal(session, pending.beastId, Config.CaptureDistance)
	local beast = ctx.Beasts.get(pending.beastId)
	if code or beast == nil then
		drop(session)
		return Result.fail(code or "not_available")
	end
	if beast.state ~= pending.state then
		-- The beast was caught and lost again since this hold began: that hold does not count.
		drop(session)
		return Result.fail("no_capture")
	end
	if ctx.deps.clock() - pending.startedAt < CaptureRules.holdSeconds(beast.state) then
		-- The capture goes on: the client may ask again once the hold is complete.
		return Result.fail("too_soon")
	end
	drop(session)
	return if load(session, pending.beastId, beast.state)
		then Result.ok(true)
		else Result.fail("not_available")
end

-- Loads the sleeping beast `beastId` as a finished capture does, without a hold and from any
-- distance (Trip.bringHome). Returns false, and changes nothing, when it does not sleep, when its
-- biome is closed to the player or when the player is dead or has no room.
function Capture.bring(session: Session, beastId: string): boolean
	local beast = ctx.Beasts.get(beastId)
	if beast == nil or beast.state ~= "Sleeping" or isLocked(session, beast) then
		return false
	elseif isOthers(session, beast) then
		return false
	end
	if Deaths.isDead(session) or hooks.freeSlots(session) < 1 then
		return false
	end
	return load(session, beastId, beast.state)
end

-- The action CaptureCancel: drops the capture in progress.
function Capture.cancel(session: Session, _args: ActionArgs): ActionResult
	drop(session)
	return Result.ok(true)
end

-- Drops every capture whose player walked out of reach of the beast, or did not get to it in LagSeconds.
-- Runs every frame: a hold that left the beast's reach for a moment is not a hold.
function Capture.check()
	local now = ctx.deps.clock()
	for session, pending in pendings do
		local beast = ctx.Beasts.get(pending.beastId)
		local position = ctx.Movement.positionOf(session)
		local distance = if beast and position
			then flatDistance(position, beast.position)
			else math.huge
		if distance <= Config.CaptureDistance or now - pending.startedAt > Config.LagSeconds then
			pending.reach = Config.CaptureDistance
		end
		if distance > pending.reach then
			drop(session)
		elseif beast and beast.state ~= pending.state then
			-- Somebody else has it: nobody goes on holding, though only CaptureFinish says why.
			Acts.stop(session, "capture")
		end
	end
end

-- Whether somebody holds next to `beastId` now; who is on the way to it does not yet.
function Capture.isHeld(beastId: string): boolean
	for _, pending in pendings do
		if pending.beastId == beastId and pending.reach <= Config.CaptureDistance then
			return true
		end
	end
	return false
end

-- Forgets the capture of a session that is closing.
function Capture.forget(session: Session)
	drop(session)
end

return Capture
