--!strict
-- Tutorial: follows the six steps of a new player by what the server sees them do, and tells their
-- client what comes next and where (decision D90). It listens to the domain, which does not know
-- it, and stops nobody: a player who does something else plays on, and the step waits. The only
-- module that writes `profile.tutorialStep` and the only one that publishes the `tutorial` key.
-- One loop, every Config/Tutorial.CheckSeconds, looks at what each player has and where to go; each
-- player runs in a pcall, so one that fails does not stop the others.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local TutorialTypes = require(ReplicatedStorage.Shared.Types.Tutorial)

type Session = Context.Session
type Point = WorldLayout.Point
type Goal = TutorialTypes.Goal

-- A player with steps left: the beast they are pointed at, what their client was told last and
-- whether a failure of theirs was already warned about.
type Follow = { target: string?, shown: TutorialTypes.TutorialView?, warned: boolean }

local SCOPE = "Tutorial"
-- The first beast is on its way until this many steps are done: captured and delivered.
local FIRST_BEAST_STEPS = 2

-- The species of each goal that is a sleeping beast.
local SPECIES: { [Goal]: string } = { capture = Config.FirstSpecies, rare = Config.RareSpecies }
table.freeze(SPECIES)

local stepDone: Packages.Signal<Session, number> = Signal.new()

local Tutorial = {}

Tutorial.name = "Tutorial"

-- Fires with 0 once the player of a new profile sees the game, then with each step done.
Tutorial.StepDone = stepDone

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The players who see the game and have steps left. No other module writes it.
local follows: { [Session]: Follow } = {}
local lastCheck = 0

local function readyProfile(session: Session): Profile.Profile?
	return if session.state == "ready" then session.profile else nil
end

-- What the player of `session` has now, for the steps they do not have to do again.
local function factsOf(session: Session): TutorialRules.Facts
	local upgrades, rares = 0, 0
	for _, name in Economy.UpgradeNames do
		upgrades += ctx.Upgrades.levelOf(session, name)
	end
	for _, entry in ctx.Pen.entriesOf(session) do
		if TutorialRules.isRare(entry.species) then
			rares += 1
		end
	end
	return { speed = ctx.Treadmill.speedOf(session), upgrades = upgrades, rares = rares }
end

-- Writes each step up to `done`, tells it one by one and in order, and asks for one save.
local function advance(session: Session, profile: Profile.Profile, done: number)
	if done <= profile.tutorialStep then
		return
	end
	for step = profile.tutorialStep + 1, done do
		profile.tutorialStep = step
		stepDone:Fire(session, step)
	end
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
end

-- The player of `session` did `fact`: their step moves on if it was waiting for it.
local function happened(session: Session, fact: TutorialTypes.Fact)
	local profile = readyProfile(session)
	if follows[session] and profile then
		advance(session, profile, TutorialRules.next(profile.tutorialStep, fact))
	end
end

-- The nearest sleeping beast of `species` to `from`, on the ground; nil when none sleeps.
local function nearest(species: string, from: Point): Beast.Record?
	local found: Beast.Record? = nil
	local least = math.huge
	for _, beast in ctx.Beasts.all() do
		if beast.species ~= species or beast.state ~= "Sleeping" then
			continue
		end
		local studs = (beast.position.X - from.x) ^ 2 + (beast.position.Z - from.z) ^ 2
		if studs < least then
			found, least = beast, studs
		end
	end
	return found
end

-- The beast of `species` the player is pointed at: the same one while it sleeps, so the arrow does
-- not jump as others wake up, and then the one with the shortest way to `home`, their delivery
-- zone. The way home is what empties the bar: the nearest to a player who just lost a Snorehorn at
-- the far side of Meadow would be lost too.
local function targetOf(follow: Follow, species: string, home: Point): Point?
	local current = if follow.target then ctx.Beasts.get(follow.target) else nil
	if current == nil or current.state ~= "Sleeping" or current.species ~= species then
		current = nearest(species, home)
	end
	follow.target = if current then current.id else nil
	return if current then { x = current.position.X, z = current.position.Z } else nil
end

-- Where `goal` is for the player of `session`; nil for one in the interface, without a plot and
-- while no beast of its species sleeps.
local function placeOf(session: Session, follow: Follow, goal: Goal): Point?
	local index = ctx.World.plotOf(session)
	if index == nil then
		return nil
	end
	local plot = WorldLayout.plot(index)
	local species = SPECIES[goal]
	if species then
		return targetOf(follow, species, plot.delivery.center)
	end
	follow.target = nil
	if goal == "deliver" or goal == "bring" then
		return plot.delivery.center
	elseif goal == "collect" then
		return plot.plate.center
	elseif goal == "train" then
		return plot.treadmill
	end
	return nil
end

-- Whether the client that was told `shown` already shows step `step`, `goal` and `at`.
local function isShown(
	shown: TutorialTypes.TutorialView?,
	step: number,
	goal: Goal,
	at: Point?
): boolean
	local known = if shown then shown.at else nil
	local same = if known and at then known.x == at.x and known.z == at.z else known == at
	return shown ~= nil and shown.step == step and shown.goal == goal and same
end

-- One check of one player: skips what they already did and tells their client what comes next and
-- where, if that changed. After the last step it clears the key and lets go of them.
local function checkOne(session: Session, follow: Follow)
	local profile = readyProfile(session)
	if profile == nil then
		return
	end
	advance(session, profile, TutorialRules.settle(profile.tutorialStep, factsOf(session)))
	local goal = TutorialRules.goalOf(profile.tutorialStep, ctx.Trip.countOf(session) > 0)
	if goal == nil then
		follows[session] = nil
		ctx.PlayerStateSync.set(session, "tutorial", nil)
		return
	end
	local step, at = profile.tutorialStep + 1, placeOf(session, follow, goal)
	if not isShown(follow.shown, step, goal, at) then
		follow.shown = { step = step, goal = goal, at = at }
		ctx.PlayerStateSync.set(session, "tutorial", follow.shown)
	end
end

-- One check of `session` that cannot stop the others: a failure is counted, and warned about once.
local function tryCheck(session: Session, follow: Follow)
	local ok, failure = pcall(checkOne, session, follow)
	if ok then
		return
	end
	Log.count(SCOPE, "tick_failed")
	if not follow.warned then
		follow.warned = true
		Log.warn(SCOPE, `the tutorial of user {session.userId} failed: {tostring(failure)}`)
	end
end

local function check()
	local now = ctx.deps.clock()
	if now - lastCheck < Config.CheckSeconds then
		return
	end
	lastCheck = now
	debug.profilebegin(SCOPE)
	for session, follow in follows do
		tryCheck(session, follow)
	end
	debug.profileend()
end

-- The beast `beastId` is in the arms of the player of `session`: the first step. Until the first
-- delivery Trip is asked not to let a first Common wake up.
local function loaded(session: Session, beastId: string)
	happened(session, "captured")
	local profile = readyProfile(session)
	local beast = ctx.Beasts.get(beastId)
	if follows[session] == nil or profile == nil or beast == nil then
		return
	end
	if profile.tutorialStep < FIRST_BEAST_STEPS and beast.species == Config.FirstSpecies then
		ctx.Trip.setEscapeProtection(session, true)
	end
end

-- The beast `beastId` went into the pen of the player of `session`, or was sold as it arrived.
local function delivered(session: Session, beastId: string)
	happened(session, "delivered")
	local beast = ctx.Beasts.get(beastId)
	if beast and TutorialRules.isRare(beast.species) then
		happened(session, "rare")
	end
end

-- The player of `session` sees the game: their tutorial starts, or goes on where they left it,
-- with what they already carry.
local function begin(session: Session)
	local profile = readyProfile(session)
	if profile == nil or follows[session] then
		return
	end
	local follow: Follow = { target = nil, shown = nil, warned = false }
	follows[session] = follow
	session.trove:Add(function()
		follows[session] = nil
	end)
	if profile.tutorialStep == 0 then
		stepDone:Fire(session, 0)
	end
	for _, beastId in ctx.Trip.cargoOf(session) do
		loaded(session, beastId)
	end
	tryCheck(session, follow)
end

-- The profile of `session` is loaded: a player with steps left starts once they see the game.
local function ready(session: Session)
	local profile = readyProfile(session)
	if profile == nil or profile.tutorialStep >= TutorialRules.STEPS then
		return
	end
	local whenConnected = ctx.deps.whenConnected
	if whenConnected == nil then
		begin(session)
		return
	end
	local stop = whenConnected(session.player, function()
		begin(session)
	end)
	session.trove:Add(function()
		stop()
	end)
end

-- Stores dependencies. Must not yield.
function Tutorial.init(context: Context.ServerContext)
	ctx = context
end

-- Follows the sessions as they get ready, the ones already ready included, hears each fact from
-- the service that owns it and starts the loop.
function Tutorial.start()
	lastCheck = ctx.deps.clock()
	connections:Connect(ctx.Trip.BeastLoaded, loaded)
	connections:Connect(ctx.Trip.BeastDelivered, delivered)
	connections:Connect(ctx.Pen.Collected, function(session: Session)
		happened(session, "collected")
	end)
	connections:Connect(ctx.Upgrades.UpgradeBought, function(session: Session)
		happened(session, "upgraded")
	end)
	connections:Connect(ctx.PlayerSession.SessionReady, ready)
	for _, session in ctx.PlayerSession.all() do
		ready(session)
	end
	connections:Connect(ctx.deps.frame, check)
end

-- The steps the player of `session` did, 0 to 6; 0 without a profile.
function Tutorial.stepOf(session: Session): number
	local profile = session.profile
	return if profile then profile.tutorialStep else 0
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TutorialService = Tutorial

return service
