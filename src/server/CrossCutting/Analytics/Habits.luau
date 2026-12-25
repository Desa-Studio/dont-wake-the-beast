--!strict
-- Habits: what Analytics tells of the things a player may do or not (spec 011, AD): the mother, the Dream Bed, Sam,
-- the goals and the bubbles of the treadmill. It only listens; who stands by Sam nobody tells, so it looks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local AnalyticsMap = require(ReplicatedStorage.Shared.Rules.AnalyticsMap)
local BubbleRules = require(ReplicatedStorage.Shared.Rules.BubbleRules)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local AnalyticsTypes = require(ReplicatedStorage.Shared.Types.Analytics)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type Session = Context.Session

export type Send = (session: Session, event: AnalyticsTypes.Event?) -> ()

-- A training in course: since when, and how many bubbles they popped.
type Run = { read from: number, popped: number }

-- How often it looks who stands by Sam.
local LOOK_SECONDS = 1

local Habits = {}

local ctx: Context.ServerContext
local send: Send
local lookedAt = 0
-- Who trains now, and the visit of Sam in which each player was last seen by him. The keys are weak: a training can
-- end after SessionClosing.
-- Reason: setmetatable returns a type of its own; these are read as plain tables.
local runs: { [Session]: Run } = setmetatable({}, { __mode = "k" }) :: any
local nearIn: { [Session]: number } = setmetatable({}, { __mode = "k" }) :: any

local function trained(session: Session, on: boolean)
	local now, run = ctx.deps.clock(), runs[session]
	if on then
		runs[session] = { from = now, popped = 0 }
	elseif run then
		runs[session] = nil
		local out = BubbleRules.numberAt(run.from, now)
		send(session, AnalyticsMap.training(now - run.from, run.popped, out))
	end
end

local function popped(session: Session)
	local run = runs[session]
	if run then
		run.popped += 1
	end
end

-- Whether Sam sells to the player of `session`: a new one learns the game first, and their client has no window.
local function isBuyer(session: Session): boolean
	local profile = session.profile
	return session.state == "ready"
		and profile ~= nil
		and profile.tutorialStep >= TutorialRules.STEPS
end

-- Tells who stands where Sam sells, once per visit.
function Habits.look()
	local now = ctx.deps.clock()
	if now - lookedAt < LOOK_SECONDS then
		return
	end
	lookedAt = now
	local moment = PeddlerRules.at(ctx.Night.now())
	if moment.phase ~= "Open" or not ctx.Switches.values().sam then
		return
	end
	for _, session in ctx.PlayerSession.all() do
		local at = if nearIn[session] ~= moment.visit then ctx.Movement.positionOf(session) else nil
		if at and isBuyer(session) and PeddlerRules.canReach({ x = at.X, z = at.Z }) then
			nearIn[session] = moment.visit
			send(session, AnalyticsMap.samNear())
		end
	end
end

-- Follows what the services tell, and hands each event to `sendTo`, until `connections` is cleaned.
function Habits.start(context: Context.ServerContext, connections: Packages.Trove, sendTo: Send)
	ctx, send = context, sendTo
	connections:Connect(
		ctx.Guards.Ended,
		function(session: Session, how: TripTypes.GuardEnd, biome: string, isFirst: boolean)
			send(session, AnalyticsMap.mother(how, biome, isFirst))
		end
	)
	connections:Connect(
		ctx.Pen.BedUsed,
		function(session: Session, use: Economy.BedUse, dream: number)
			send(session, AnalyticsMap.bed(use, dream))
		end
	)
	connections:Connect(ctx.Peddler.Bought, function(session: Session, offer: Peddler.Offer)
		send(session, AnalyticsMap.samBought(offer.goods))
	end)
	connections:Connect(
		ctx.Goals.Claimed,
		function(session: Session, goal: Goal.Goal, number: number)
			send(session, AnalyticsMap.goal(goal, number, #Goals.List))
		end
	)
	connections:Connect(ctx.Treadmill.TrainingChanged, trained)
	connections:Connect(ctx.Treadmill.BubblePopped, popped)
end

return Habits
