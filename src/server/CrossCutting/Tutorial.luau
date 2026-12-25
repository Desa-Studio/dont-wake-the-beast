--!strict
-- Tutorial: follows the six steps of a new player by what the server sees them do, and tells their
-- client what comes next and where (decision D90). It listens to the domain, which does not know
-- it, and stops nobody: a player who does something else plays on, and the step waits. Only this
-- module writes `profile.tutorialStep` and publishes the `tutorial` key. One loop, every
-- Config/Tutorial.CheckSeconds, looks at what each player has and where they have to go.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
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
-- The beast laid near the entrance for each new player. No other module writes it.
local firsts: { [Session]: string } = {}
-- The players, by UserId, whose first beast somebody else took: they get no other on this server.
local robbed: { [number]: true } = {}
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

-- Whether the coins of the player of `session` pay the next level of any upgrade.
local function canUpgrade(session: Session): boolean
	local coins, hasCart = ctx.Wallet.balanceOf(session), ctx.Rebirth.cartsOf(session) > 0
	for _, name in Economy.UpgradeNames do
		local level = ctx.Upgrades.levelOf(session, name)
		local input = { name = name, level = level, coins = coins, hasCart = hasCart }
		if UpgradeRules.canBuy(input) then
			return true
		end
	end
	return false
end

-- What the player of `session` is shown with `done` steps done; nil once all are. An upgrade they
-- cannot pay yet starts on the plate.
local function goalFor(session: Session, done: number): Goal?
	local goal = TutorialRules.goalOf(done, ctx.Trip.countOf(session) > 0)
	return if goal == "upgrade" and not canUpgrade(session) then "collect" else goal
end

-- Asks Trip not to let the beast `beastId`, in the arms of the player of `session`, wake up if it
-- is the one that `done` steps protect. It lasts until the trip ends.
local function protect(session: Session, beastId: string, done: number)
	local beast = ctx.Beasts.get(beastId)
	if beast and beast.species == TutorialRules.protectedSpecies(done) then
		ctx.Trip.setEscapeProtection(session, beastId)
	end
end

-- Writes each step up to `done`, tells it one by one and in order, and asks for one save. A step
-- that protects another species starts with what is already in the arms.
local function advance(session: Session, profile: Profile.Profile, done: number)
	if done <= profile.tutorialStep then
		return
	end
	local before = TutorialRules.protectedSpecies(profile.tutorialStep)
	for step = profile.tutorialStep + 1, done do
		profile.tutorialStep = step
		stepDone:Fire(session, step)
	end
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	if TutorialRules.protectedSpecies(done) ~= before then
		for _, beastId in ctx.Trip.cargoOf(session) do
			protect(session, beastId, done)
		end
	end
end

-- The player of `session` did `fact`: their step moves on if it was waiting for it.
local function happened(session: Session, fact: TutorialTypes.Fact)
	local profile = readyProfile(session)
	if follows[session] and profile then
		advance(session, profile, TutorialRules.next(profile.tutorialStep, fact))
	end
end

-- Every beast that is not Large: those are too heavy for a new player to bring home asleep (D96).
local function withoutLarge(beasts: { Beast.Record }): { Beast.Record }
	local rest = {}
	for _, beast in beasts do
		if beast.size ~= "Large" then
			table.insert(rest, beast)
		end
	end
	return rest
end

-- The beast of `species` the player is pointed at: the same one while it sleeps, and then the one
-- nearest their delivery zone: the way home empties the bar. A Large one only when no other sleeps.
-- Neighbours get others if there are.
local function targetOf(follow: Follow, species: string, home: Point): Point?
	local current = if follow.target then ctx.Beasts.get(follow.target) else nil
	if current == nil or current.state ~= "Sleeping" or current.species ~= species then
		local taken: { [string]: true } = {}
		for _, other in follows do
			if other ~= follow and other.target then
				taken[other.target] = true
			end
		end
		-- And those of who has not started yet.
		for _, beastId in firsts do
			taken[beastId] = true
		end
		local beasts = ctx.Beasts.all()
		current = TutorialRules.nearest(withoutLarge(beasts), species, home, taken)
			or TutorialRules.nearest(beasts, species, home, taken)
	end
	follow.target = if current then current.id else nil
	return if current then { x = current.position.X, z = current.position.Z } else nil
end

-- Where `goal` is for the player of `session`; nil without a plot and while no beast of its species
-- sleeps.
local function placeOf(session: Session, follow: Follow, goal: Goal): Point?
	local index = ctx.World.plotOf(session)
	if index == nil then
		return nil
	end
	local species = SPECIES[goal]
	if species then
		return targetOf(follow, species, WorldLayout.plot(index).delivery.center)
	end
	follow.target = nil
	return TutorialRules.placeIn(index, goal)
end

-- What the client of `session` is told of `goal`, with `done` steps done.
local function viewOf(
	session: Session,
	follow: Follow,
	goal: Goal,
	done: number
): TutorialTypes.TutorialView
	return { step = done + 1, goal = goal, at = placeOf(session, follow, goal) }
end

-- A follow of who starts: told nothing, and pointed at their own first beast if they have one.
local function newFollow(session: Session): Follow
	return { target = firsts[session], shown = nil, warned = false }
end

-- Takes away the first beast of `session` if it still sleeps; one that somebody else took stays theirs.
local function clearFirst(session: Session)
	local beastId = firsts[session]
	if beastId then
		firsts[session] = nil
		if not ctx.Beasts.apply(beastId, "Vanished") then
			robbed[session.userId] = true
		end
	end
end

-- Lays a beast of their own near the entrance for the player of `session`, who never took one: only their
-- first trip gets shorter. Once somebody else takes it there is no other, not even if they leave and come back.
local function layFirst(session: Session)
	local index = ctx.World.plotOf(session)
	if index == nil or robbed[session.userId] or ctx.Trip.countOf(session) > 0 then
		return
	end
	local taken: { Point } = {}
	for _, beastId in firsts do
		local beast = ctx.Beasts.get(beastId)
		if beast and beast.state == "Sleeping" then
			table.insert(taken, { x = beast.position.X, z = beast.position.Z })
		end
	end
	local point = TutorialRules.firstPoint(SpawnRules.seedOf(ctx.deps), index, taken)
	if point then
		local position = Vector3.new(point.x, 0, point.z)
		firsts[session] = ctx.Beasts.layFor(session.userId, Config.FirstSpecies, position)
		session.trove:Add(function()
			clearFirst(session)
		end)
	end
end

-- One check of one player: skips what they already did and tells their client what comes next and
-- where, if that changed. After the last step it clears the key and lets go of them.
local function checkOne(session: Session, follow: Follow)
	local profile = readyProfile(session)
	if profile == nil then
		return
	end
	advance(session, profile, TutorialRules.settle(profile.tutorialStep, factsOf(session)))
	local goal = goalFor(session, profile.tutorialStep)
	if goal == nil then
		follows[session] = nil
		ctx.PlayerStateSync.set(session, "tutorial", nil)
		return
	end
	local view = viewOf(session, follow, goal, profile.tutorialStep)
	if not TutorialRules.isShown(follow.shown, view) then
		follow.shown = view
		ctx.PlayerStateSync.set(session, "tutorial", view)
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

-- The beast `beastId` is in the arms of the player of `session`: the first step.
local function loaded(session: Session, beastId: string)
	if firsts[session] == beastId then
		firsts[session] = nil
	end
	clearFirst(session)
	happened(session, "captured")
	local profile = readyProfile(session)
	if follows[session] and profile then
		protect(session, beastId, profile.tutorialStep)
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
	local follow = newFollow(session)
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

-- Tells the client of `session` its step with the rest of the profile: it keeps from a new player what the
-- tutorial does not need, and would show it for the seconds they take to see the game.
local function announce(session: Session, profile: Profile.Profile)
	local done = TutorialRules.settle(profile.tutorialStep, factsOf(session))
	local goal = goalFor(session, done)
	if goal then
		ctx.PlayerStateSync.set(
			session,
			"tutorial",
			viewOf(session, newFollow(session), goal, done)
		)
	end
end

-- The profile of `session` is loaded: a player with steps left starts once they see the game.
local function ready(session: Session)
	local profile = readyProfile(session)
	if profile == nil or profile.tutorialStep >= TutorialRules.STEPS then
		return
	end
	if profile.tutorialStep == 0 and not pcall(layFirst, session) then
		Log.count(SCOPE, "first_failed")
	end
	-- One that fails leaves the tutorial to start as if nothing had been told.
	if not pcall(announce, session, profile) then
		Log.count(SCOPE, "announce_failed")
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

-- Hears each fact from its service, starts the loop and follows the sessions, ready ones included.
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
	connections:Connect(ctx.deps.frame, check)
	for _, session in ctx.PlayerSession.all() do
		-- In its own thread, as the signal runs it: one that fails stops only itself.
		task.spawn(ready, session)
	end
end

-- The steps the player of `session` did, 0 to 6; 0 without a profile.
function Tutorial.stepOf(session: Session): number
	local profile = session.profile
	return if profile then profile.tutorialStep else 0
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TutorialService = Tutorial

return service
