--!strict
-- Goals: pays what the player is asked to do once the tutorial is over (spec 006). It tells their client
-- how many goals they collected, and answers ClaimGoal: the goal in course, once, and only when what the
-- server knows of the player meets it. The client works out how far they are with the same rules, so
-- nothing here runs in a loop. Only this module writes `profile.goalsDone`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type Session = Context.Session

local SCOPE = "Goals"
local KEY = "goals"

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
	}
end

-- Tells the client of `session` how many goals they did, once the tutorial is over.
local function publish(session: Session)
	local profile = readyProfile(session)
	if profile and profile.tutorialStep >= TutorialRules.STEPS then
		ctx.PlayerStateSync.set(session, KEY, profile.goalsDone)
	end
end

-- Pays the player of `session` the goal `number` and returns its coins. Refuses, and changes nothing, for
-- any goal but the one in course and for one that is not met.
local function claim(session: Session, number: number): Result.Result<number>
	local profile = readyProfile(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local goal = GoalRules.at(profile.goalsDone)
	local isOver = profile.tutorialStep >= TutorialRules.STEPS
	if goal == nil or not isOver or number ~= profile.goalsDone + 1 then
		return Result.fail("wrong_goal")
	elseif not GoalRules.isMet(goal, factsOf(session, profile)) then
		return Result.fail("incomplete")
	end
	-- From the check to the count nothing yields: no second request finds the coins paid and the goal
	-- still in course, and no save takes one without the other.
	local reward = GoalRules.reward(ctx.Pen.rateOf(session))
	local paid = ctx.Wallet.change(session, reward, "goal")
	if not paid.ok then
		return paid
	end
	profile.goalsDone = number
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

-- Follows the end of each tutorial and the sessions that become ready, the ones already ready included, and
-- answers ClaimGoal.
function Goals.start()
	connections:Connect(ctx.Tutorial.StepDone, publish)
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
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
