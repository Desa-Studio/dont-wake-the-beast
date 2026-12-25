--!strict
-- Goals: pays what the player is asked to do once the tutorial is over (specs 006 and 009). It tells their
-- client which goals they collected, counts for the errand in course each beast that comes home, and answers
-- ClaimGoal: once each, and only when what the server knows of the player meets it. The client works out how
-- far they are with the same rules, so nothing here runs in a loop. Only this module writes
-- `profile.goalsDone` and `profile.goalTally`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Goals)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type Session = Context.Session

local SCOPE = "Goals"
local KEY, TALLY_KEY = "goals", "goalTally"

local Goals = {}

Goals.name = "Goals"

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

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

-- Counts the beast `beastId`, which the player of `session` brought home, for their errand if it is one of
-- those it asks for.
local function delivered(session: Session, beastId: string)
	local profile, beast = readyProfile(session), ctx.Beasts.get(beastId)
	if profile == nil or beast == nil or profile.goalsDone < Config.ErrandsFrom then
		return
	end
	local tally = profile.goalTally
	local errand = GoalRules.errand(tally.errands)
	local entry = { species = beast.species, mutation = beast.mutation, size = beast.size }
	if tally.count < errand.Need and GoalRules.counts(errand, entry) then
		tally.count += 1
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

-- Marks the goal `number`, which is `goal`, as paid.
local function mark(profile: Profile.Profile, number: number, goal: Goal.Goal)
	local tally = profile.goalTally
	if goal.Kind == "errand" then
		tally.errands += 1
		tally.count = 0
	elseif number > #Config.List then
		tally.big[goal.Id] = true
	else
		profile.goalsDone = number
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
	local reward = GoalRules.reward(ctx.Pen.rateOf(session), goal)
	local paid = ctx.Wallet.change(session, reward, "goal")
	if not paid.ok then
		return paid
	end
	mark(profile, number, goal)
	publish(session)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
	return Result.ok(reward)
end

-- Stores dependencies. Must not yield.
function Goals.init(context: Context.ServerContext)
	ctx = context
end

-- Follows the end of each tutorial, what the goals count and the sessions that become ready, the ones already
-- ready included, and answers ClaimGoal.
function Goals.start()
	connections:Connect(ctx.Tutorial.StepDone, publish)
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	connections:Connect(ctx.Trip.BeastDelivered, delivered)
	connections:Connect(ctx.Giant.Calmed, calmed)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
	ctx.NetRouter.handle("ClaimGoal", function(session: Session, args: Context.ActionArgs)
		return claim(session, args.goal)
	end)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.GoalsService = Goals

return service
