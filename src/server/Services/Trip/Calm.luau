--!strict
-- Calm: the Calm charges of each player and the Calm each one has in progress, on their own cargo
-- or on that of a player nearby (decision D58: a player may help while carrying). A Calm takes
-- CalmSeconds standing still; while it lasts the bars of the calmed cargo stop. It spends a charge
-- only when it completes; the one of another player is free once a minute (Help). Asked for by who still
-- slides to a stop, it waits for that, and the bars fall meanwhile: nobody calms on the move (spec 005). The
-- charges are not saved (decision D55).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Trip)
local HelpRules = require(ReplicatedStorage.Shared.Rules.HelpRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local Acts = require(script.Parent.Acts)
local Deaths = require(script.Parent.Deaths)
local Ending = require(script.Parent.Ending)
local Escape = require(script.Parent.Escape)
local Help = require(script.Parent.Help)
local HelpPauses = require(script.Parent.HelpPauses)
local Holds = require(script.Parent.Holds)
local Meters = require(script.Parent.Meters)

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type ServerContext = Context.ServerContext
type Session = Context.Session

-- What a player asked to calm: whose cargo, as they said it, and how far that player may get meanwhile.
type Asked = { target: Session, targetUserId: number?, reach: number }

-- A Calm in progress: whose cargo it calms and how far they may be, where its player stood, and when it
-- started and completes, on the clock the clients share.
type Calming =
	{ target: Session, reach: number, origin: Vector3, startedAt: number, endsAt: number }

-- A Calm that waits for its player to stop: what they asked for, and until when.
type Waiting = { asked: Asked, untilAt: number }

-- Where a player was in the last frame, and when they last were on the move.
type Step = { position: Vector3, at: number, movedAt: number }

-- How a Calm ends: it lasted all of its time, who gives it cut it short, or something else did.
type End = "done" | "cut" | "lost"

local Calm = {}

local ctx: ServerContext
-- The charges each open session has left, and the Calm each one has in progress. No other module
-- writes them.
local charges: { [Session]: number } = {}
local calms: { [Session]: Calming } = {}
-- The Calm each session waits to begin, and the last step of each one that holds charges.
local waits: { [Session]: Waiting } = {}
local steps: { [Session]: Step } = {}

-- The name of the hold the Calm of `session` puts on the cargo it calms.
local function causeOf(session: Session): string
	return `calm:{session.userId}`
end

-- How far `a` is from `b` on the ground: jumping in place does not count as moving.
local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- How many charges the player of `session` holds at most: the level of their Calm Kit decides.
local function maxOf(session: Session): number
	return UpgradeRules.calmCharges(ctx.Upgrades.levelOf(session, "CalmKit"))
end

local function publishCharges(session: Session)
	ctx.PlayerStateSync.set(session, "calmCharges", charges[session])
end

-- The session whose cargo `targetUserId` names: the caller's own when it is nil, otherwise
-- another player who is in the game. nil for anyone else.
local function targetOf(session: Session, targetUserId: number?): Session?
	if targetUserId == nil then
		return session
	end
	if targetUserId == session.userId then
		return nil
	end
	for _, other in ctx.PlayerSession.all() do
		if other.userId == targetUserId and other.state == "ready" then
			return other
		end
	end
	return nil
end

-- Whether the players of `session` and `target` are within `studs` of each other.
local function near(session: Session, target: Session, studs: number): boolean
	local from = ctx.Movement.positionOf(session)
	local to = ctx.Movement.positionOf(target)
	return from ~= nil and to ~= nil and flatDistance(from, to) <= studs
end

-- Why `session` cannot calm the cargo of `target`, another player no farther than `studs`, now; nil when it can.
local function refusal(session: Session, target: Session?, studs: number): string?
	if calms[session] then
		return "busy"
	end
	local isFree = target ~= nil and target ~= session and Help.isFree(session)
	if (charges[session] or 0) < 1 and not isFree then
		return "no_charges"
	end
	if target == nil or Escape.isOpen(target) or HelpPauses.isPaused(session, target) then
		return "not_available"
	end
	if not Meters.belowMax(target) then
		return "nothing_to_calm"
	end
	if target ~= session and not near(session, target, studs) then
		return "too_far"
	end
	return nil
end

-- Tells the player of `target` who helps them now: of several, the one who began last.
local function showHelper(target: Session)
	local helper: Session?, endsAt = nil, 0
	for session, calming in calms do
		if calming.target == target and session ~= target and calming.endsAt >= endsAt then
			helper, endsAt = session, calming.endsAt
		end
	end
	Help.show(target, helper, endsAt)
end

-- A Calm of `session` lasted all of its time: it raises the lowest bar of `target` and spends a charge, unless it
-- was the free help of the minute. When another one filled the bars meanwhile it does nothing and takes nothing.
local function complete(session: Session, target: Session)
	if Meters.count(target) == 0 or not Meters.belowMax(target) then
		return
	end
	Ending.calmed(session, target)
	Meters.calm(target)
	if target == session or not Help.takeFree(session) then
		charges[session] -= 1
		publishCharges(session)
	end
end

-- Ends the Calm of `session`: the calmed bars fall again. One that did not complete takes from the bars what they
-- would have lost without it (decision D59), so that cancelling and starting again never keeps a bar stopped.
local function stop(session: Session, how: End)
	waits[session] = nil
	local calming = calms[session]
	if calming == nil then
		return
	end
	calms[session] = nil
	Acts.stop(session, "calm")
	if how == "done" then
		complete(session, calming.target)
	elseif how == "cut" and calming.target ~= session then
		HelpPauses.cut(session, calming.target)
	end
	-- A completed Calm paid for the seconds it held. One that did not gives back the seconds no paid
	-- cause held and no other Calm still holds (Holds).
	if how == "done" then
		Holds.hold(calming.target, causeOf(session), false)
	else
		Meters.drain(calming.target, Holds.release(calming.target, causeOf(session)))
	end
	ctx.PlayerStateSync.set(session, "calm", nil)
	if calming.target ~= session then
		showHelper(calming.target)
	end
end

-- Begins the Calm `session` `asked` for, with its player standing at `origin`.
local function begin(session: Session, asked: Asked, origin: Vector3)
	local target = asked.target
	local startedAt = Meters.now()
	local endsAt = startedAt + Config.CalmSeconds
	calms[session] = {
		target = target,
		reach = asked.reach,
		origin = origin,
		startedAt = startedAt,
		endsAt = endsAt,
	}
	Holds.hold(target, causeOf(session), true)
	local view: TripTypes.CalmView = { endsAt = endsAt, targetUserId = asked.targetUserId }
	ctx.PlayerStateSync.set(session, "calm", view)
	Acts.start(session, "calm")
	if target ~= session then
		showHelper(target)
	end
end

-- Looks at whether the player of `session` goes faster than CalmRestSpeed now.
local function follow(session: Session, now: number)
	local position, last = ctx.Movement.positionOf(session), steps[session]
	if position == nil then
		steps[session] = nil
	elseif last == nil then
		steps[session] = { position = position, at = now, movedAt = -math.huge }
	elseif now > last.at then
		local studs = flatDistance(position, last.position)
		if studs > Config.CalmRestSpeed * (now - last.at) then
			last.movedAt = now
		end
		last.position, last.at = position, now
	end
end

-- Whether the player of `step` is on the move. A frame in which the engine did not move them is no rest.
local function isMoving(step: Step, now: number): boolean
	return now - step.movedAt < Config.CalmRestSeconds
end

-- Begins the Calm that `session` waits for once its player stands, or forgets it when it is late or
-- cannot be any more.
local function settle(session: Session, waiting: Waiting, now: number)
	local step = steps[session]
	if step and isMoving(step, now) and now <= waiting.untilAt then
		return
	end
	waits[session] = nil
	-- Whoever still moves is late. The other one went on running meanwhile: they were near when it was asked for.
	local isStanding = step ~= nil and not isMoving(step, now)
	local asked = waiting.asked
	if step and isStanding and refusal(session, asked.target, asked.reach) == nil then
		begin(session, asked, step.position)
	end
end

-- Why the Calm of `session` cannot go on, nil while it can: its player stands still, near the player they
-- help, who still carries something.
local function brokenBy(session: Session, calming: Calming): End?
	local position = ctx.Movement.positionOf(session)
	if position == nil or flatDistance(position, calming.origin) > Config.CalmMoveTolerance then
		return "cut"
	end
	local target = calming.target
	local isNear = target == session or near(session, target, calming.reach)
	return if Meters.count(target) > 0 and isNear then nil else "lost"
end

-- Stores the context. Must not yield.
function Calm.init(context: ServerContext)
	ctx = context
	HelpPauses.init(context)
end

-- Gives a session that opened every charge it has room for.
function Calm.track(session: Session)
	charges[session] = maxOf(session)
	publishCharges(session)
	Help.publishFree(session)
	HelpPauses.publish(session)
end

-- Cancels, without spending, every Calm on the cargo of `session`: its escape window opened.
function Calm.release(session: Session)
	for helper, calming in calms do
		if calming.target == session then
			stop(helper, "lost")
		end
	end
	for helper, waiting in waits do
		if waiting.asked.target == session then
			waits[helper] = nil
		end
	end
end

-- The same, and the Calm of `session` wherever it is: its player died or is leaving.
function Calm.drop(session: Session)
	stop(session, "cut")
	Calm.release(session)
end

-- Cancels, without spending, every Calm of a session that is closing, and forgets its charges.
function Calm.forget(session: Session)
	Calm.drop(session)
	charges[session], steps[session] = nil, nil
end

-- How many charges the player of `session` has left.
function Calm.chargesOf(session: Session): number
	return charges[session] or 0
end

-- Fills the charges of `session` up to the most its Calm Kit allows: its player is in their own
-- delivery zone, or their profile just loaded.
function Calm.refill(session: Session)
	if charges[session] then
		charges[session] = maxOf(session)
		publishCharges(session)
	end
end

-- As `refill`, for the shop: false, and no change, when no charge is missing.
function Calm.top(session: Session): boolean
	local held = charges[session]
	if held == nil or held >= maxOf(session) then
		return false
	end
	Calm.refill(session)
	return true
end

-- The player of `session` bought a level of `name`: one of the Calm Kit gives one more charge at
-- once, never above the most it allows (decision D65).
function Calm.upgraded(session: Session, name: Economy.UpgradeName)
	local held = charges[session]
	if name == "CalmKit" and held then
		charges[session] = math.min(held + 1, maxOf(session))
		publishCharges(session)
	end
end

-- The action CalmStart: calms the own cargo, or that of the player `args.targetUserId`, at once or as
-- soon as the player stands. A dead player calms nothing.
function Calm.start(session: Session, args: ActionArgs): ActionResult
	if Deaths.isDead(session) then
		return Result.fail("not_available")
	end
	local target = targetOf(session, args.targetUserId)
	-- Pressing again before they stand renews what waits: it was near when it was asked for.
	local waiting = waits[session]
	local before = if waiting and waiting.asked.target == target then waiting.asked else nil
	local pace = if target then ctx.Movement.walkSpeedOf(target) else 0
	local code = refusal(session, target, if before then before.reach else HelpRules.askReach(pace))
	local origin = ctx.Movement.positionOf(session)
	if code or target == nil or origin == nil then
		return Result.fail(code or "not_available")
	end
	local reach = if before then before.reach else HelpRules.reach(pace)
	local asked: Asked = { target = target, targetUserId = args.targetUserId, reach = reach }
	local step = steps[session]
	if step and isMoving(step, Meters.now()) then
		waits[session] = { asked = asked, untilAt = Meters.now() + Config.CalmWaitSeconds }
	else
		waits[session] = nil
		begin(session, asked, origin)
	end
	return Result.ok(true)
end

-- The action CalmCancel: stops the Calm in progress without spending.
function Calm.cancel(session: Session, _args: ActionArgs): ActionResult
	stop(session, "cut")
	return Result.ok(true)
end

-- The player of `session` was reborn: the Calm Kit is back at 0 and the charges go to what level 0
-- gives (D73). A Calm they had in progress, helping someone, ends without spending, so it does not
-- take a charge of the new ones.
function Calm.reborn(session: Session)
	stop(session, "lost")
	Calm.refill(session)
end

-- Cancels every Calm that cannot go on, and begins those whose player stopped. Runs every frame: a step
-- out of place and back between two checks is still a step.
function Calm.watch()
	local now = Meters.now()
	for session in charges do
		follow(session, now)
	end
	for session, waiting in waits do
		settle(session, waiting, now)
	end
	for session, calming in calms do
		local how = brokenBy(session, calming)
		if how then
			stop(session, how)
		end
	end
end

-- Completes every Calm that lasted CalmSeconds.
function Calm.check()
	local now = Meters.now()
	for session, calming in calms do
		if now >= calming.endsAt then
			stop(session, "done")
		end
	end
end

return Calm
