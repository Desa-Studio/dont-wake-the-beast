--!strict
-- Goals: pays what the player is asked to do once the tutorial is over (specs 006 and 009). It tells their
-- client which goals they collected, counts what the errand in course asks for, and answers
-- ClaimGoal: once each, and only when what the server knows of the player meets it. The client works out how
-- far they are with the same rules, so the one loop here is for what no module tells of: who trains, who stands by a
-- giant and who has no beast near for the trip they are sent on (Near). Only this module writes `profile.goalsDone` and `profile.goalTally`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Goals)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Near = require(script.Near)

type Session = Context.Session

local SCOPE = "Goals"
local KEY, TALLY_KEY = "goals", "goalTally"
-- How often it looks who trains and who stands by a giant.
local WATCH_SECONDS = 1
-- The Id of the goal of a first Energy Drink.
local FIRST_DRINK = "drink"

local claimed: Packages.Signal<Session, Goal.Goal, number> = Signal.new()

local Goals = {}

Goals.name = "Goals"

-- Fires with each goal a player was paid and its number.
Goals.Claimed = claimed

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local watchedAt = 0

local function readyProfile(session: Session): Profile.Profile?
	return if session.state == "ready" then session.profile else nil
end

-- What the server knows of the player of `session` for the goals.
local function factsOf(session: Session, profile: Profile.Profile): Goal.Facts
	return {
		beasts = ctx.Pen.countOf(session),
		speed = ctx.Treadmill.speedOf(session),
		rebirths = ctx.Rebirth.rebirthsOf(session),
		upgrades = profile.upgrades,
		biomes = ctx.Biomes.ownedOf(session),
		collection = profile.collection,
		coins = ctx.Wallet.balanceOf(session),
		penSpace = ctx.Pen.capacityOf(session),
		giant = profile.goalTally.giant,
		drank = GoalRules.drinkPaid(profile.goalTally),
		helped = profile.goalTally.big[Config.Deeds.Helped] == true,
		tucked = profile.goalTally.big[Config.Deeds.Tucked] == true,
		early = GoalRules.earlyOf(profile.goalTally),
	}
end

-- Tells the client of `session` which goals they did, once the tutorial is over. The tally is copied, since
-- this module writes on it.
local function publish(session: Session)
	local profile = readyProfile(session)
	if profile and profile.tutorialStep >= TutorialRules.STEPS then
		ctx.PlayerStateSync.set(session, KEY, profile.goalsDone)
		local tally = table.clone(profile.goalTally)
		tally.big = table.clone(tally.big)
		ctx.PlayerStateSync.set(session, TALLY_KEY, tally)
	end
end

-- The errand in course of the player of `session`, if it is of `task` and is not done, and their profile.
local function errandOf(session: Session, task: Goal.Task): (Goal.Goal?, Profile.Profile?)
	local profile = readyProfile(session)
	if profile == nil or profile.goalsDone < Config.ErrandsFrom then
		return nil, nil
	end
	local errand = ErrandRules.at(profile.goalTally.errands)
	local isOpen = errand.Task == task and profile.goalTally.count < errand.Need
	return if isOpen then errand else nil, profile
end

-- Counts one more for the errand in course of the player of `session`, whose profile is `profile`.
local function count(session: Session, profile: Profile.Profile)
	profile.goalTally.count += 1
	publish(session)
end

-- The trip that the player of `session` is sent on and has not done, and their profile: one between two goals of the
-- list, or one of the list that has a beast near, for which only so many are laid: who sells what they bring would
-- have them for ever.
local function tripOf(session: Session): (Goal.Goal?, Profile.Profile?)
	local profile = readyProfile(session)
	if profile == nil or profile.tutorialStep < TutorialRules.STEPS then
		return nil, nil
	end
	local tally, done = profile.goalTally, profile.goalsDone
	local between = GoalRules.between(done, tally, ctx.Rebirth.rebirthsOf(session))
	local goal, most = between, if between then between.Need else Config.NearMost
	if between == nil then
		local listed = GoalRules.at(done)
		goal = if listed and listed.Lay then listed else nil
	end
	local isOpen = goal ~= nil and goal.Task == "bring" and tally.count < most
	return if isOpen then goal else nil, profile
end

-- Notes that a beast of `biome` came home to the player of `session`: before it opened, it is not one hauled from there,
-- and the goal of that one waits for another.
local function noteBiome(session: Session, biome: string)
	local profile = readyProfile(session)
	if profile == nil then
		return
	end
	local big, early = profile.goalTally.big, GoalRules.earlyMark(biome)
	local mark = if ctx.Biomes.isOpen(session, biome) then GoalRules.hauledMark(biome) else early
	-- Who never brought one early needs no mark: what they have collected says it.
	if not big[mark] and (mark == early or big[early]) then
		big[mark] = true
		publish(session)
	end
end

-- Counts the beast `beastId`, which the player of `session` brought home, if their errand or their trip asks for it.
-- One of the tutorial, or the golden one that comes after it, is of no goal.
local function delivered(session: Session, beastId: string)
	local errand, profile = errandOf(session, "bring")
	if errand == nil and ctx.Tutorial.follows(session) ~= "steps" then
		errand, profile = tripOf(session)
	end
	local beast = ctx.Beasts.get(beastId)
	if beast then
		noteBiome(session, BeastRegistry.get(beast.species).biome)
	end
	if errand and profile and beast then
		local entry = { species = beast.species, mutation = beast.mutation, size = beast.size }
		if ErrandRules.counts(errand, entry) then
			count(session, profile)
		end
	end
end

local function upgraded(session: Session)
	local errand, profile = errandOf(session, "upgrade")
	if errand and profile then
		count(session, profile)
	end
end

-- Counts a second on the treadmill, or a giant that is near, for the errand that asks for it.
local function watch(session: Session)
	local training, profile = errandOf(session, "train")
	if training and profile and ctx.Treadmill.isTraining(session) then
		count(session, profile)
		return
	end
	local visit, visitor = errandOf(session, "visit")
	local position = if visit then ctx.Movement.positionOf(session) else nil
	if visitor and position then
		local name = ErrandRules.giantOf(visitor.goalTally.errands, ctx.Biomes.ownedOf(session))
		if name and ErrandRules.isVisiting(name, position) then
			count(session, visitor)
		end
	end
end

-- Has the beast of the goal in course of the player of `session` sleep near. The one of the tutorial goes first.
local function layNear(session: Session)
	local goal, profile = tripOf(session)
	if profile == nil then
		return
	end
	local isLeft = goal ~= nil
		and not ctx.Tutorial.follows(session)
		and not GoalRules.isMet(goal, factsOf(session, profile), profile.goalTally)
	Near.keep(session, if isLeft then goal else nil)
end

-- The one loop of the module: once a second, who trains or goes to see a giant for their errand, and who is sent on
-- a trip.
local function onFrame()
	local now = ctx.deps.clock()
	if now - watchedAt < WATCH_SECONDS then
		return
	end
	debug.profilebegin(SCOPE)
	watchedAt = now
	for _, session in ctx.PlayerSession.all() do
		watch(session)
		layNear(session)
	end
	debug.profileend()
end

-- Passes by the errands that the player of `session` cannot start now, unless the one in course began.
local function startErrand(session: Session, profile: Profile.Profile)
	local tally = profile.goalTally
	if profile.goalsDone >= Config.ErrandsFrom and tally.count == 0 then
		tally.errands = ErrandRules.start(tally.errands, factsOf(session, profile))
	end
end

-- Takes for done the goal of a first Energy Drink of who had one before it was theirs: there is nothing to
-- show them, nor a price to give back. Any drink leaves its end in the profile.
local function skipDrink(profile: Profile.Profile)
	local isDone = profile.goalsDone >= #Config.List and profile.drinkUntil > 0
	if isDone and GoalRules.drinkPaid(profile.goalTally) == nil then
		profile.goalTally.big[FIRST_DRINK] = true
	end
end

-- Notes that a beast of the player of `session` went to the Dream Bed, now or, by what `profile` says, before.
local function noteNap(session: Session, profile: Profile.Profile)
	local big, mark = profile.goalTally.big, Config.Deeds.Tucked
	-- First the bed: asking for it opens the pen of who has just come, where a dream may be over by now.
	local isAsleep = ctx.Pen.bedOf(session) ~= nil
	if (isAsleep or profile.dreamsDone > 0) and not big[mark] then
		big[mark] = true
		publish(session)
	end
end

local function bedChanged(session: Session)
	local profile = readyProfile(session)
	if profile then
		noteNap(session, profile)
	end
end

-- Finds the player of `session`, who has just come or been reborn, an errand they can do, and tells their
-- client.
local function open(session: Session)
	local profile = readyProfile(session)
	if profile then
		skipDrink(profile)
		noteNap(session, profile)
		startErrand(session, profile)
		publish(session)
	end
end

-- Notes that the player of `session` helped to calm a giant, for the goal of doing it once.
local function calmed(session: Session)
	local profile = readyProfile(session)
	if profile and not profile.goalTally.giant then
		profile.goalTally.giant = true
		publish(session)
	end
end

-- Notes the first Energy Drink the player of `session` buys once its goal is theirs, at their treadmill or from
-- the night peddler, and the first beast of another player they calm, which Trip pays for: the reason of a change
-- of coins tells.
local function coinsChanged(session: Session, delta: number, reason: Economy.CoinReason)
	local isDrink = reason == "drink" or reason == "peddlerDrink"
	local profile = if isDrink or reason == "help" then readyProfile(session) else nil
	if profile == nil then
		return
	end
	local tally, mark = profile.goalTally, Config.Deeds.Helped
	if isDrink then
		if profile.goalsDone < #Config.List or GoalRules.drinkPaid(tally) ~= nil then
			return
		end
		mark = GoalRules.drinkMark(-delta)
	end
	if not tally.big[mark] then
		tally.big[mark] = true
		publish(session)
	end
end

-- Marks the goal `number`, which is `goal`, as paid.
local function mark(profile: Profile.Profile, number: number, goal: Goal.Goal)
	local tally = profile.goalTally
	-- Of the list too, up to the errands: a trip that a rebirth took leaves what it counted.
	if goal.Kind == "errand" or number <= Config.ErrandsFrom then
		tally.count = 0
	end
	if number > #Config.List + #Config.Big then
		tally.errands += 1
	elseif number > #Config.List then
		tally.big[goal.Id] = true
	else
		profile.goalsDone = number
		skipDrink(profile)
	end
end

-- Pays the player of `session` what comes next while they have it done already and it is one that nobody has to read
-- then (Types/Goal.Skips): who trained past a stretch of the treadmill is sent for the next beast.
local function skipDone(session: Session, profile: Profile.Profile)
	while true do
		local facts = factsOf(session, profile)
		local step = GoalRules.next(profile.goalsDone, profile.goalTally, facts)
		local reward = GoalRules.reward(ctx.Pen.rateOf(session), step.goal)
		if not (step.isMet and step.goal.Skips) then
			return
		elseif not ctx.Wallet.change(session, reward, "goal").ok then
			return
		end
		mark(profile, step.number, step.goal)
		claimed:Fire(session, step.goal, step.number)
	end
end

-- Pays the player of `session` the goal `number` and returns its coins. Refuses, and changes nothing, for
-- any goal that is not theirs to claim now and for one that is not met.
local function claim(session: Session, number: number): Result.Result<number>
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local facts = factsOf(session, profile)
	local goal, isMet = GoalRules.claimed(number, profile.goalsDone, profile.goalTally, facts)
	local isOver = profile.tutorialStep >= TutorialRules.STEPS
	if goal == nil or not isOver then
		return Result.fail("wrong_goal")
	elseif not isMet then
		return Result.fail("incomplete")
	end
	-- From the check to the count nothing yields: no second request finds the coins paid and the goal
	-- still in course, and no save takes one without the other.
	local reward = GoalRules.reward(ctx.Pen.rateOf(session), goal, facts.drank)
	local paid = ctx.Wallet.change(session, reward, "goal")
	if not paid.ok then
		return paid
	end
	mark(profile, number, goal)
	claimed:Fire(session, goal, number)
	skipDone(session, profile)
	startErrand(session, profile)
	layNear(session)
	publish(session)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(reward)
end

-- Stores dependencies. Must not yield.
function Goals.init(context: Context.ServerContext)
	ctx = context
	Near.init(context)
end

-- Follows the end of each tutorial, what the goals count and the sessions that become ready, the ones already
-- ready included, and answers ClaimGoal.
function Goals.start()
	connections:Connect(ctx.Tutorial.StepDone, publish)
	connections:Connect(ctx.PlayerSession.SessionReady, open)
	connections:Connect(ctx.Trip.BeastDelivered, delivered)
	connections:Connect(ctx.Giant.Calmed, calmed)
	connections:Connect(ctx.Pen.BedChanged, bedChanged)
	connections:Connect(ctx.Upgrades.UpgradeBought, upgraded)
	connections:Connect(ctx.Wallet.CoinsChanged, coinsChanged)
	-- It takes the Speed: a giant that was near is far now.
	connections:Connect(ctx.Rebirth.Rebirthed, open)
	watchedAt = ctx.deps.clock()
	connections:Connect(ctx.deps.frame, onFrame)
	for _, session in ctx.PlayerSession.all() do
		open(session)
	end
	ctx.NetRouter.handle("ClaimGoal", function(session: Session, args: Context.ActionArgs)
		return claim(session, args.goal)
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.GoalsService = Goals

return service
