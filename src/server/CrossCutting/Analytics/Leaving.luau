--!strict
-- Leaving: what Analytics tells of how long a player lasts (spec 011, AD): how long each step of the tutorial took
-- a new one and what each was at when they left: a mother, a beast that got away, a trip, the treadmill.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Analytics)
local AnalyticsMap = require(ReplicatedStorage.Shared.Rules.AnalyticsMap)
local AnalyticsTypes = require(ReplicatedStorage.Shared.Types.Analytics)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

type Session = Context.Session

-- The last thing that went against a player, and when.
type Strike = { read what: AnalyticsTypes.LeftAt, read at: number }

local Leaving = {}

local ctx: Context.ServerContext
-- When each player came, when a new one saw the game and the last strike of each. The keys are weak, so nothing here
-- has to say when to forget a session.
-- Reason: setmetatable returns a type of its own; these are read as plain tables.
local cameAt: { [Session]: number } = setmetatable({}, { __mode = "k" }) :: any
local sawAt: { [Session]: number } = setmetatable({}, { __mode = "k" }) :: any
local strikes: { [Session]: Strike } = setmetatable({}, { __mode = "k" }) :: any

local function strike(session: Session, what: AnalyticsTypes.LeftAt)
	strikes[session] = { what = what, at = ctx.deps.clock() }
end

-- What the player of `session`, who is leaving, was at.
local function whatOf(session: Session): AnalyticsTypes.LeftAt
	local last = strikes[session]
	if session.profile == nil then
		return "Loading"
	elseif ctx.Guards.isAfter(session) then
		return "Mother"
	elseif last and ctx.deps.clock() - last.at < Config.StruckSeconds then
		return last.what
	elseif ctx.Trip.countOf(session) > 0 then
		return "Carrying"
	end
	return if ctx.Treadmill.isTraining(session) then "Training" else "Walking"
end

-- The event of a new player who has `done` steps of the tutorial done, or nil for the first mark and for who began in
-- another session.
function Leaving.step(session: Session, done: number): AnalyticsTypes.Event?
	local now, saw = ctx.deps.clock(), sawAt[session]
	if done == 0 then
		sawAt[session] = now
	end
	return if saw then AnalyticsMap.stepSeconds(done, now - saw) else nil
end

-- The event of the player of `session`, who is leaving. It has to be asked before the others let go of them.
function Leaving.of(session: Session): AnalyticsTypes.Event
	local profile, now = session.profile, ctx.deps.clock()
	local stage = AnalyticsMap.stageOf(
		if profile then profile.tutorialStep else nil,
		if profile then profile.rebirths else nil
	)
	return AnalyticsMap.left(whatOf(session), stage, now - (cameAt[session] or now))
end

-- Follows who comes and what goes against them, until `connections` is cleaned.
function Leaving.start(context: Context.ServerContext, connections: Packages.Trove)
	ctx = context
	connections:Add(ctx.PlayerSession.observe(function(session: Session)
		cameAt[session] = ctx.deps.clock()
	end))
	connections:Connect(ctx.Guards.Ended, function(session: Session, how: TripTypes.GuardEnd)
		-- One that left for the night, or for a beast they no longer had, scared nobody away.
		if how ~= "Gone" then
			strike(session, "Mother")
		end
	end)
	connections:Connect(ctx.Trip.BeastEscaped, function(session: Session)
		strike(session, "Escape")
	end)
end

return Leaving
