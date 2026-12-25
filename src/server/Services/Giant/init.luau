--!strict
-- Giant: every half hour one of the sleeping giants of the map begins to wake up and everybody on the
-- server calms it together (spec 007, G1). Rules/GiantRules says when, which and how much calm it takes;
-- Helpers, who calms it. Calmed, it pays those who helped and no bar falls by itself for a while; not
-- calmed, it sneezes and nobody loses anything. The only module that publishes the `giant` key.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local GiantTypes = require(ReplicatedStorage.Shared.Types.Giant)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Helpers = require(script.Helpers)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- The giant that wakes up. `value` is its calm at `at`, both of the last frame.
type Awakening = {
	name: string,
	stirsAt: number,
	wakesAt: number,
	endsAt: number,
	goal: number,
	value: number,
	at: number,
	ending: GiantTypes.Ending?,
	endedAt: number,
	paid: { [Session]: number },
	-- When the clients were last told, with which helpers and what goal, and when the players were last
	-- counted.
	toldAt: number,
	toldVersion: number,
	toldGoal: number,
	countedAt: number,
}

local SCOPE = "Giant"
local KEY = "giant"
-- What it is called among what holds the bars of a trip.
local CAUSE = "giant"

local calmed: Packages.Signal<Session> = Signal.new()

local Giant = {}

Giant.name = "Giant"
-- Fires for each player who helped enough to calm one (Types/Giant).
Giant.Calmed = calmed

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local awakening: Awakening? = nil
-- The next time the clock wakes one up.
local nextMoment: GiantRules.Moment
-- Until when no bar falls by itself; nil when they do.
local deepUntil: number? = nil

local function serverNow(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else ctx.deps.clock()
end

local function readySessions(): { Session }
	local ready = {}
	for _, session in ctx.PlayerSession.all() do
		if session.state == "ready" then
			table.insert(ready, session)
		end
	end
	return ready
end

-- Tells the client of a ready `session` how the giant is, or that none wakes up.
local function publish(session: Session)
	if session.state ~= "ready" then
		return
	end
	local current = awakening
	if current == nil then
		ctx.PlayerStateSync.set(session, KEY, nil)
		return
	end
	local rate = if current.ending then 0 else Helpers.count()
	local view: GiantTypes.GiantView = {
		name = current.name,
		stirsAt = current.stirsAt,
		wakesAt = current.wakesAt,
		endsAt = current.endsAt,
		goal = current.goal,
		bar = { value = current.value, at = current.at, rate = rate },
		calming = current.ending == nil and Helpers.isCalming(session),
		helped = Helpers.secondsOf(session),
		ending = current.ending,
		endedAt = if current.ending then current.endedAt else nil,
		paid = current.paid[session],
	}
	ctx.PlayerStateSync.set(session, KEY, view)
end

local function publishAll()
	local current = awakening
	if current then
		current.toldAt, current.toldVersion, current.toldGoal =
			current.at, Helpers.version(), current.goal
	end
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
end

-- Stops every bar of `session` while the beasts sleep deep, and lets them go after it.
local function holdTrip(session: Session)
	ctx.Trip.hold(session, CAUSE, deepUntil ~= nil)
end

local function setDeep(untilAt: number?)
	deepUntil = untilAt
	for _, session in ctx.PlayerSession.all() do
		holdTrip(session)
	end
end

-- Pays every player who helped long enough.
local function pay(current: Awakening)
	for _, session in readySessions() do
		if GiantRules.isPaid(Helpers.secondsOf(session)) then
			ctx.Badges.award(session, "GiantCalmed")
			calmed:Fire(session)
			local reward = GiantRules.reward(ctx.Pen.rateOf(session))
			if ctx.Wallet.change(session, reward, "giant").ok then
				current.paid[session] = reward
				if not ctx.Persistence.saveSoon(session) then
					Log.count(SCOPE, "save_failed")
				end
			end
		end
	end
end

local function finish(current: Awakening, ending: GiantTypes.Ending, now: number)
	current.ending, current.endedAt = ending, now
	if ending == "Calmed" then
		pay(current)
		setDeep(now + Config.DeepSleepSeconds)
	end
	publishAll()
	Helpers.clear()
end

-- One that begins to stir at `stirsAt`, for the players there are at `now`.
local function begin(name: string, stirsAt: number, now: number)
	local wakesAt, endsAt = GiantRules.spanFrom(stirsAt)
	Helpers.clear()
	awakening = {
		name = name,
		stirsAt = stirsAt,
		wakesAt = wakesAt,
		endsAt = endsAt,
		goal = GiantRules.goalFor(#readySessions()),
		value = 0,
		at = now,
		ending = nil,
		endedAt = 0,
		paid = {},
		toldAt = now,
		toldVersion = 0,
		toldGoal = 0,
		countedAt = now,
	}
	publishAll()
end

-- The one whose turn it is, for the players on the server; nil without any.
local function pick(turn: number): string?
	local walkers: { GiantRules.Walker } = {}
	for _, session in readySessions() do
		table.insert(walkers, {
			biomes = ctx.Biomes.ownedOf(session),
			walkSpeed = MovementRules.walkSpeed(ctx.Treadmill.speedOf(session)),
		})
	end
	return if #walkers > 0 then GiantRules.pick(turn, walkers) else nil
end

-- Wakes one up when the clock of the night says, which a trial may have moved ahead. A server that starts,
-- or gets its first player, halfway joins the others.
local function watchClock(now: number)
	local clock = ctx.Night.now()
	if clock >= nextMoment.endsAt then
		nextMoment = GiantRules.at(math.max(clock, nextMoment.overAt))
	elseif clock >= nextMoment.stirsAt then
		local name = pick(nextMoment.turn)
		if name then
			begin(name, now - (clock - nextMoment.stirsAt), now)
			nextMoment = GiantRules.at(nextMoment.overAt)
		end
	end
end

-- Adds the calm since the last frame, lets go of who cannot go on and ends it when it is calm or its time
-- is up.
local function stepWaking(current: Awakening, now: number)
	local elapsed = math.min(now, current.endsAt) - math.max(current.at, current.wakesAt)
	if elapsed > 0 then
		Helpers.credit(elapsed)
		current.value = math.min(current.goal, current.value + Helpers.count() * elapsed)
	end
	current.at = now
	Helpers.watch(current.name, now)
	if current.value >= current.goal then
		finish(current, "Calmed", now)
	elseif now >= current.endsAt then
		finish(current, "Sneezed", now)
	end
end

local function step(current: Awakening, now: number)
	if current.ending then
		if now >= current.endedAt + Config.EndSeconds then
			awakening = nil
			publishAll()
		end
		return
	end
	if now - current.countedAt >= Config.TellSeconds then
		current.countedAt = now
		-- Until it wakes up the goal follows the players; from then on who comes in does not raise it.
		local goal = GiantRules.goalFor(#readySessions())
		current.goal = if now < current.wakesAt then goal else math.min(current.goal, goal)
	end
	stepWaking(current, now)
	local isNews = Helpers.version() ~= current.toldVersion or current.goal ~= current.toldGoal
	if current.ending == nil and isNews and now - current.toldAt >= Config.TellSeconds then
		publishAll()
	end
end

-- The one loop of the module.
local function onFrame()
	debug.profilebegin(SCOPE)
	local now = serverNow()
	if awakening then
		step(awakening, now)
	else
		watchClock(now)
	end
	if deepUntil and now >= deepUntil then
		setDeep(nil)
	end
	debug.profileend()
end

-- The action GiantCalm: the player begins to calm the giant, or stops.
local function calm(session: Session, args: Context.ActionArgs): Context.ActionResult
	local current = awakening
	local now = serverNow()
	if args.on ~= true then
		Helpers.stop(session)
		return Result.ok(true)
	elseif current == nil or current.ending or now < current.wakesAt then
		return Result.fail("not_available")
	end
	local refusal = Helpers.ask(session, current.name, now)
	return if refusal then Result.fail(refusal) else Result.ok(true)
end

-- Stores dependencies and creates state. Must not yield.
function Giant.init(context: ServerContext)
	ctx = context
	Helpers.init(context)
end

-- Follows the clock from now on and the sessions, and answers GiantCalm.
function Giant.start()
	nextMoment = GiantRules.at(ctx.Night.now())
	ctx.NetRouter.handle("GiantCalm", calm)
	connections:Connect(ctx.PlayerSession.SessionReady, function(session: Session)
		publish(session)
		holdTrip(session)
	end)
	connections:Connect(ctx.PlayerSession.SessionClosing, function(session: Session)
		Helpers.forget(session)
		if awakening then
			awakening.paid[session] = nil
		end
	end)
	connections:Connect(ctx.deps.frame, onFrame)
end

-- The name of the giant that wakes up now, or nil.
function Giant.current(): string?
	return if awakening then awakening.name else nil
end

-- Begins to wake up `name` now, or the one whose turn it is (Types/Giant).
function Giant.wakeNow(name: string?): string?
	local chosen = name or pick(nextMoment.turn)
	local isKnown = chosen ~= nil and Config.Places[chosen] ~= nil
	if awakening or not isKnown or chosen == nil or #readySessions() == 0 then
		return nil
	end
	local now = serverNow()
	begin(chosen, now, now)
	return chosen
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.GiantService = Giant

return service
