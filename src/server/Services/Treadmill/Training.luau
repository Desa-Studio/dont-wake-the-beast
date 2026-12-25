--!strict
-- Training: who trains on their treadmill now and what they gained (decision D71). Each rider has a
-- Progress.Training on the clock the clients share; crediting writes TreadmillRules.speedAt in
-- `profile.speed` and starts the next training there. A Speed that is not a finite number of 0 or
-- more is never written: a broken drink end or save does not inflate it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Treadmill)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Progress = require(ReplicatedStorage.Shared.Types.Progress)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- What the treadmill gives the training: until when the drink of a session boosts it, and what to
-- do each time a player gets on (true) or off (false).
export type Hooks = {
	read boostOf: (session: Session) -> number,
	read changed: (session: Session, on: boolean) -> (),
}

-- A player on their treadmill: the training in progress, the Humanoid and what stops listening to
-- it. `letGo` once they stopped walking since they got on; `walksSince`, when they began to walk
-- again.
type Rider = {
	training: Progress.Training,
	stops: { () -> () },
	humanoid: Humanoid?,
	letGo: boolean,
	walksSince: number?,
}

local SCOPE = "Treadmill"

local Training = {}

local ctx: ServerContext
local hooks: Hooks
-- Who trains now. No other module writes it.
local riders: { [Session]: Rider } = {}

-- Stores the context and what the treadmill gives the training. Must not yield.
function Training.init(context: ServerContext, treadmillHooks: Hooks)
	ctx = context
	hooks = treadmillHooks
end

-- The time every training is measured on: the clock the clients share (decision D53).
function Training.now(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else ctx.deps.clock()
end

-- Writes `value` as the Speed of `profile` and tells the client. Refuses and counts a value that is
-- not a finite number of 0 or more (NaN compares false, so it is refused too).
function Training.writeSpeed(session: Session, profile: Profile.Profile, value: number): boolean
	if not (value >= 0 and value < math.huge) then
		Log.count(SCOPE, "bad_speed")
		return false
	end
	profile.speed = value
	ctx.PlayerStateSync.set(session, "speed", value)
	return true
end

-- A training of `session` that holds `speed` at `at`, at the gain of its treadmill level, its step
-- of the shop's ladder and VIP; without a shop, of the level alone.
local function trainingFrom(session: Session, speed: number, at: number): Progress.Training
	local profile = session.profile
	local level = if profile then profile.rebirths else 0
	local shop: Context.ShopService? = ctx.Shop
	local ladder = if shop then shop.speedMultiplier(session) else 1
	local isVip = shop ~= nil and shop.hasPass(session, "Vip")
	local rate = TreadmillRules.gainPerSecond(level, ladder, isVip, false)
	return table.freeze({
		speed = speed,
		at = at,
		rate = rate,
		boostedUntil = hooks.boostOf(session),
	})
end

-- Whether `position` is on the treadmill of plot `index`, grown MountReach studs on each side.
function Training.onTreadmill(index: number, position: Vector3): boolean
	local plot = WorldLayout.plot(index)
	local reach = 2 * Config.MountReach
	local size = { x = plot.treadmillSize.x + reach, z = plot.treadmillSize.z + reach }
	return WorldLayout.inRectangle({ x = position.X, z = position.Z }, plot.treadmill, size)
end

-- Whether the player of `session` trains.
function Training.isOn(session: Session): boolean
	return riders[session] ~= nil
end

-- The training in progress of the player of `session`, or nil while they do not train.
function Training.of(session: Session): Progress.Training?
	local rider = riders[session]
	return if rider then rider.training else nil
end

-- Takes the player of `session` off the treadmill; with `credited`, after crediting what they
-- gained until now. Does nothing for a player who does not train.
function Training.stop(session: Session, credited: boolean)
	local rider = riders[session]
	if rider == nil then
		return
	end
	riders[session] = nil
	for _, stopListening in rider.stops do
		stopListening()
	end
	local profile = session.profile
	if credited and profile then
		Training.writeSpeed(
			session,
			profile,
			TreadmillRules.speedAt(rider.training, Training.now())
		)
	end
	ctx.PlayerStateSync.set(session, "training", nil)
	hooks.changed(session, false)
end

-- Starts the next training of the rider of `session` from `speed` at `at`, and tells the client.
local function restart(session: Session, rider: Rider, speed: number, at: number)
	rider.training = trainingFrom(session, speed, at)
	ctx.PlayerStateSync.set(session, "training", rider.training)
end

-- Credits the player of `session` what they gained until `at` and starts their next training
-- there, with the drink they have now; a Speed that cannot be written takes them off without it.
function Training.refresh(session: Session, at: number)
	local rider = riders[session]
	local profile = session.profile
	if rider == nil then
		return
	end
	local value = TreadmillRules.speedAt(rider.training, at)
	if profile == nil or not Training.writeSpeed(session, profile, value) then
		Training.stop(session, false)
		return
	end
	restart(session, rider, value, at)
end

-- Starts the next training of a player who trains from the Speed their profile holds at `at`, so
-- that the next credit does not overwrite what was added to it.
function Training.restartFromProfile(session: Session, at: number)
	local rider = riders[session]
	local profile = session.profile
	if rider and profile then
		restart(session, rider, profile.speed, at)
	end
end

-- Takes the player of `session` off, credited, when their character jumps or dies.
local function listen(session: Session, rider: Rider)
	local character = session.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return
	end
	local function getOff()
		Training.stop(session, true)
	end
	rider.humanoid = humanoid
	table.insert(rider.stops, ctx.deps.humanoidEvents.onJumped(humanoid, getOff))
	table.insert(rider.stops, ctx.deps.humanoidEvents.onDied(humanoid, getOff))
end

-- Puts the player of `session`, whose profile holds `speed`, on the belt at `belt` and starts their
-- training now. The training is made first: a level without a row throws before anything changes.
function Training.begin(session: Session, speed: number, belt: CFrame)
	local rider: Rider = {
		training = trainingFrom(session, speed, Training.now()),
		stops = {},
		humanoid = nil,
		letGo = false,
		walksSince = nil,
	}
	ctx.Movement.teleport(session, belt)
	riders[session] = rider
	listen(session, rider)
	ctx.PlayerStateSync.set(session, "training", rider.training)
	hooks.changed(session, true)
end

-- Counts and warns about a session whose tick threw. It is warned once per training: the tick
-- takes that player off.
local function tickFailed(session: Session, failure: unknown)
	Log.count(SCOPE, "tick_failed")
	Log.warn(SCOPE, `the tick of user {session.userId} failed: {tostring(failure)}`)
end

-- Credits the player of `session` until `at`, or takes them off, credited, once they left their
-- treadmill or have no character. A session that is no longer ready (the store ended its profile
-- session, decision D68) gets off without a credit: nothing written from then on is saved.
local function tickSession(session: Session, at: number)
	if session.state ~= "ready" then
		Training.stop(session, false)
		return
	end
	local position = ctx.Movement.positionOf(session)
	local index = ctx.World.plotOf(session)
	if position and index and Training.onTreadmill(index, position) then
		Training.refresh(session, at)
	else
		Training.stop(session, true)
	end
end

-- Takes the player of `session` off, credited, once they walk: a push of WalkOffPush or more held for
-- WalkOffSeconds until `at`. The walk that brought them there does not count until they let go.
local function watchSession(session: Session, at: number)
	local rider = riders[session]
	local humanoid = if rider then rider.humanoid else nil
	if humanoid == nil then
		return
	end
	if ctx.deps.humanoidEvents.pushOf(humanoid) < Config.WalkOffPush then
		rider.letGo, rider.walksSince = true, nil
	elseif rider.letGo then
		local since = rider.walksSince or at
		rider.walksSince = since
		if at - since >= Config.WalkOffSeconds then
			Training.stop(session, true)
		end
	end
end

-- Runs `step` at `at` for every player who trains. A session that throws is counted and taken off
-- without a credit, so it does not stay on the belt gaining nothing; the others still get theirs.
-- Getting it off runs in its own pcall too: `stop` forgets the rider first, so a throw after that
-- still leaves the player off, and the loop goes on.
local function eachRider(step: (session: Session, at: number) -> (), at: number)
	for session in riders do
		local ok, failure = pcall(step, session, at)
		if not ok then
			tickFailed(session, failure)
			local stopped, stopFailure = pcall(Training.stop, session, false)
			if not stopped then
				tickFailed(session, stopFailure)
			end
		end
	end
end

-- Credits every player who trains until `at`.
function Training.tick(at: number)
	eachRider(tickSession, at)
end

-- Takes off every player who walks at `at`. Runs every frame.
function Training.watch(at: number)
	eachRider(watchSession, at)
end

return Training
