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
local Deaths = require(script.Parent.Deaths)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ServerContext = Context.ServerContext
type Session = Context.Session

-- What Capture asks of Trip: how much room a player has left and what to do with a loaded beast.
export type Hooks = {
	read freeSlots: (session: Session) -> number,
	read loaded: (session: Session, beastId: string, wasLoose: boolean) -> (),
}

-- A capture a player started and has not finished yet, and the state the beast was in then.
type Pending = { beastId: string, state: Beast.State, startedAt: number }

local Capture = {}

local ctx: ServerContext
local hooks: Hooks
-- The capture each session has in progress. No other module writes it.
local pendings: { [Session]: Pending } = {}

-- How far `a` is from `b` on the ground: the height of a player's chest does not count.
local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Whether the biome `species` comes from is closed to the player of `session`: they cannot capture
-- it, wherever it is now (decision D78). A spec that boots Trip without Biomes closes none.
local function isLocked(session: Session, species: string): boolean
	local biomes: Context.BiomesService? = ctx.Biomes
	return biomes ~= nil and not biomes.isOpen(session, BeastRegistry.get(species).biome)
end

-- Why the player of `session` cannot capture `beastId` right now, or nil when they can.
local function refusal(session: Session, beastId: string): string?
	local beast = ctx.Beasts.get(beastId)
	local position = ctx.Movement.positionOf(session)
	if beast == nil or position == nil or Deaths.isDead(session) then
		return "not_available"
	end
	if beast.state ~= "Gone" and isLocked(session, beast.species) then
		return "locked"
	end
	local allowed, code = CaptureRules.canCapture({
		distance = flatDistance(position, beast.position),
		freeSlots = hooks.freeSlots(session),
		state = beast.state,
		noticedUntil = ctx.Beasts.noticedUntil(beastId, session.userId),
		now = ctx.deps.clock(),
		lostByMe = beast.lostBy == session.userId,
	})
	return if allowed then nil else code or "not_available"
end

-- Stores the context and what Trip does with a loaded beast. Must not yield.
function Capture.init(context: ServerContext, tripHooks: Hooks)
	ctx = context
	hooks = tripHooks
end

-- The action CaptureStart: starts holding next to `args.beastId`.
function Capture.start(session: Session, args: ActionArgs): ActionResult
	local code = refusal(session, args.beastId)
	local beast = ctx.Beasts.get(args.beastId)
	if code or beast == nil then
		return Result.fail(code or "not_available")
	end
	pendings[session] =
		{ beastId = args.beastId, state = beast.state, startedAt = ctx.deps.clock() }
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
	local code = refusal(session, pending.beastId)
	local beast = ctx.Beasts.get(pending.beastId)
	if code or beast == nil then
		pendings[session] = nil
		return Result.fail(code or "not_available")
	end
	if beast.state ~= pending.state then
		-- The beast was caught and lost again since this hold began: that hold does not count.
		pendings[session] = nil
		return Result.fail("no_capture")
	end
	if ctx.deps.clock() - pending.startedAt < CaptureRules.holdSeconds(beast.state) then
		-- The capture goes on: the client may ask again once the hold is complete.
		return Result.fail("too_soon")
	end
	pendings[session] = nil
	-- A sleeping beast is captured; one that somebody lost is caught again.
	local wasLoose = beast.state == "Loose"
	local event: Beast.Event = if wasLoose then "Caught" else "Captured"
	if not ctx.Beasts.apply(pending.beastId, event) then
		return Result.fail("not_available")
	end
	-- Every client draws the beast in the arms of whoever this names; leaving Carried clears it.
	ctx.Beasts.setCarrier(pending.beastId, session.userId)
	hooks.loaded(session, pending.beastId, wasLoose)
	return Result.ok(true)
end

-- The action CaptureCancel: drops the capture in progress.
function Capture.cancel(session: Session, _args: ActionArgs): ActionResult
	pendings[session] = nil
	return Result.ok(true)
end

-- Drops every capture whose player walked out of reach of the beast. Runs every frame: a hold
-- that left the beast's reach for a moment is not a hold.
function Capture.check()
	for session, pending in pendings do
		local beast = ctx.Beasts.get(pending.beastId)
		local position = ctx.Movement.positionOf(session)
		local inReach = beast ~= nil
			and position ~= nil
			and flatDistance(position, beast.position) <= Config.CaptureDistance
		if not inReach then
			pendings[session] = nil
		end
	end
end

-- Forgets the capture of a session that is closing.
function Capture.forget(session: Session)
	pendings[session] = nil
end

return Capture
