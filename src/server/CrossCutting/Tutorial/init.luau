--!strict
-- Tutorial: follows the seven steps of a new player by what the server sees them do, and tells their
-- client what comes next and where (decision D90). It listens to the domain, which does not know
-- it, and stops nobody: a player who does something else plays on, and the step waits. Only this
-- module writes `profile.tutorialStep` and publishes the `tutorial` key. One loop, every
-- Config/Tutorial.CheckSeconds, looks at what each player has and where they have to go.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local TutorialTypes = require(ReplicatedStorage.Shared.Types.Tutorial)
local Golden = require(script.Golden)
local Laid = require(script.Laid)

type Session = Context.Session
type Point = WorldLayout.Point
type Goal = TutorialTypes.Goal

-- A player with steps left, or with a golden beast to bring: what their client was told last and whether a
-- failure of theirs was already warned about. Who did every step another day `isBack`: they are told only where the
-- golden one sleeps, and nothing of their screen is hidden.
type Follow = { shown: TutorialTypes.TutorialView?, warned: boolean, read isBack: boolean }

local SCOPE = "Tutorial"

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
-- Those and the ones who do not see the game yet: whether they did the steps another day.
local comers: { [Session]: boolean } = {}
local lastCheck = 0

local function readyProfile(session: Session): Profile.Profile?
	return if session.state == "ready" then session.profile else nil
end

-- What the player of `session` has now, for the steps they do not have to do again.
local function factsOf(session: Session): TutorialRules.Facts
	local upgrades, uncommons, rares = 0, 0, 0
	for _, name in Economy.UpgradeNames do
		upgrades += ctx.Upgrades.levelOf(session, name)
	end
	for _, entry in ctx.Pen.entriesOf(session) do
		if TutorialRules.isUncommon(entry.species) then
			uncommons += 1
		end
		if TutorialRules.isRare(entry.species) then
			rares += 1
		end
	end
	return {
		speed = ctx.Treadmill.speedOf(session),
		upgrades = upgrades,
		uncommons = uncommons,
		rares = rares,
	}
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

-- What the player of `session` is shown with `done` steps done; nil once there is nothing more. An upgrade they
-- cannot pay yet starts on the plate.
local function goalFor(session: Session, done: number): Goal?
	local isLoaded, profile = ctx.Trip.countOf(session) > 0, readyProfile(session)
	if done >= TutorialRules.STEPS then
		return if profile then Golden.goalOf(session, profile, isLoaded) else nil
	end
	local goal = TutorialRules.goalOf(done, isLoaded)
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

-- The beast of `species` nearest to `home` that sleeps for anybody, for who has none of their own. A Large one, too
-- heavy for a new player to bring home asleep (D96), only when no other sleeps.
local function nearest(species: string, home: Point): Beast.Record?
	local all: { Beast.Record }, light: { Beast.Record } = {}, {}
	for _, beast in ctx.Beasts.all() do
		if beast.laidFor == nil then
			table.insert(all, beast)
			if beast.size ~= "Large" then
				table.insert(light, beast)
			end
		end
	end
	return TutorialRules.nearest(light, species, home) or TutorialRules.nearest(all, species, home)
end

-- Where `goal` is for the player of `session`; nil without a plot and while no beast of its species
-- sleeps.
local function placeOf(session: Session, goal: Goal): Point?
	local index = ctx.World.plotOf(session)
	if index == nil then
		return nil
	end
	local id, species = Laid.keep(session, goal), Laid.wildFor(goal)
	local beast: Beast.Record? = nil
	if id then
		beast = ctx.Beasts.get(id)
	elseif species then
		beast = nearest(species, WorldLayout.plot(index).delivery.center)
	else
		return TutorialRules.placeIn(index, goal)
	end
	return if beast then { x = beast.position.X, z = beast.position.Z } else nil
end

-- What the client of `session` is told of `goal`, with `done` steps done.
local function viewOf(session: Session, goal: Goal, done: number): TutorialTypes.TutorialView
	local step = math.min(done + 1, TutorialRules.STEPS)
	return { step = step, goal = goal, at = placeOf(session, goal) }
end

-- Tells the client of `session` what to do next, or that there is nothing more.
local function tell(session: Session, view: TutorialTypes.TutorialView?, isBack: boolean)
	if isBack then
		local isAsleep = view ~= nil and view.goal == "golden"
		ctx.PlayerStateSync.set(session, "golden", if view and isAsleep then view.at else nil)
	else
		ctx.PlayerStateSync.set(session, "tutorial", view)
	end
end

-- Lets go of the player of `session`, who is asked for nothing more.
local function letGo(session: Session)
	follows[session], comers[session] = nil, nil
	Golden.forget(session)
	Laid.clear(session)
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
		letGo(session)
		tell(session, nil, follow.isBack)
		return
	end
	local view = viewOf(session, goal, profile.tutorialStep)
	if not TutorialRules.isShown(follow.shown, view) then
		follow.shown = view
		tell(session, view, follow.isBack)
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
	Golden.loaded(session, beastId)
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
	if beast and TutorialRules.isUncommon(beast.species) then
		happened(session, "uncommon")
	end
	if beast and TutorialRules.isRare(beast.species) then
		happened(session, "rare")
	end
end

-- The player of `session` brought a new `species`, or a new mutation of it. In the tutorial its coins come at once:
-- they cannot open the collection yet, where they would wait.
local function noted(session: Session, species: string)
	local follow = follows[session]
	if follow == nil or follow.isBack then
		return
	elseif not ctx.Collection.claimSpecies(session, species).ok then
		Log.count(SCOPE, "coins_failed")
	end
end

-- The player of `session` sees the game: their tutorial starts, or goes on where they left it,
-- with what they already carry. `isBack` for who did every step another day.
local function begin(session: Session, isBack: boolean)
	local profile = readyProfile(session)
	if profile == nil or follows[session] then
		return
	end
	local follow: Follow = { shown = nil, warned = false, isBack = isBack }
	follows[session] = follow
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
local function announce(session: Session, profile: Profile.Profile, isBack: boolean)
	local done = TutorialRules.settle(profile.tutorialStep, factsOf(session))
	local goal = goalFor(session, done)
	if goal then
		tell(session, viewOf(session, goal, done), isBack)
	end
end

-- The profile of `session` is loaded: a player with steps left starts once they see the game.
local function ready(session: Session)
	local profile = readyProfile(session)
	if profile == nil then
		return
	end
	local isBack = profile.tutorialStep >= TutorialRules.STEPS
	if isBack and Golden.goalOf(session, profile, false) == nil then
		return
	end
	comers[session] = isBack
	session.trove:Add(function()
		letGo(session)
	end)
	-- One that fails leaves the tutorial to start as if nothing had been told.
	if not pcall(announce, session, profile, isBack) then
		Log.count(SCOPE, "announce_failed")
	end
	local whenConnected = ctx.deps.whenConnected
	if whenConnected == nil then
		begin(session, isBack)
		return
	end
	local stop = whenConnected(session.player, function()
		begin(session, isBack)
	end)
	session.trove:Add(function()
		stop()
	end)
end

-- Stores dependencies. Must not yield.
function Tutorial.init(context: Context.ServerContext)
	ctx = context
	Laid.init(context)
	Golden.init(context)
end

-- Hears each fact from its service, starts the loop and follows the sessions, ready ones included.
function Tutorial.start()
	lastCheck = ctx.deps.clock()
	connections:Connect(ctx.Trip.BeastLoaded, loaded)
	connections:Connect(ctx.Trip.BeastDelivered, delivered)
	connections:Connect(ctx.Collection.Noted, noted)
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

-- The steps the player of `session` did, 0 to 7; 0 without a profile.
function Tutorial.stepOf(session: Session): number
	local profile = session.profile
	return if profile then profile.tutorialStep else 0
end

-- Lays a beast near for the player of `session` alone (Laid): the goals after the tutorial send them for some too.
Tutorial.layNear = Laid.place

-- What the player of `session` still does here: the steps, with what comes right after them, or only the golden beast
-- that waits for who did them another day; nil once there is nothing more.
function Tutorial.follows(session: Session): "steps" | "golden" | nil
	local isBack = comers[session]
	if isBack == nil then
		return nil
	end
	return if isBack then "golden" else "steps"
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TutorialService = Tutorial

return service
