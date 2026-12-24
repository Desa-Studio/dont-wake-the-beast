--!strict
-- Companions: which beast of their pen follows each player around, small (spec 007, M1): the best one, or
-- the one they chose with SetCompanion. It writes it on the Player for every client to draw it
-- (Controllers/CompanionView), with whether it is away, because its player carries or pulls the cart, or
-- asleep, because they train, and how many deliveries it cheered. It gives nothing: no other module reads
-- it. The choice lasts as long as the session.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local CompanionRules = require(ReplicatedStorage.Shared.Rules.CompanionRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Mood = "Away" | "Asleep"

-- What a player asked for, a key of CompanionRules or "" for the best, and the deliveries it cheered.
type Companion = { chosen: string, cheers: number }

local NAMES = Config.Attributes
local BEST = ""

local Companions = {}

Companions.name = "Companions"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local companions: { [Session]: Companion } = {}

-- Writes `value` on the player of `session` if it is another one: a change goes to every client.
local function write(session: Session, name: string, value: string | number | nil)
	if session.player:GetAttribute(name) ~= value then
		session.player:SetAttribute(name, value)
	end
end

-- Shows who follows the player of `session` now. A chosen beast that left the pen is not chosen any more.
local function showFollower(session: Session)
	local companion = companions[session]
	if companion == nil then
		return
	end
	local pen = ctx.Pen.entriesOf(session)
	if CompanionRules.find(pen, companion.chosen) == nil then
		companion.chosen = BEST
	end
	local entry = CompanionRules.follower(pen, companion.chosen)
	write(session, NAMES.Key, if entry then CompanionRules.keyOf(entry) else nil)
end

-- Shows what the companion of `session` does with what its player does now.
local function showMood(session: Session)
	if companions[session] == nil then
		return
	end
	local isAway = ctx.Trip.countOf(session) > 0 or ctx.Carts.isOut(session)
	local mood: Mood? = if isAway
		then "Away"
		elseif ctx.Treadmill.isTraining(session) then "Asleep"
		else nil
	write(session, NAMES.Mood, mood)
end

local function opened(session: Session)
	if companions[session] or session.state ~= "ready" then
		return
	end
	companions[session] = { chosen = BEST, cheers = 0 }
	write(session, NAMES.Cheers, 0)
	showFollower(session)
	showMood(session)
end

local function delivered(session: Session)
	local companion = companions[session]
	if companion then
		companion.cheers += 1
		write(session, NAMES.Cheers, companion.cheers)
	end
end

-- The action SetCompanion: the beast of the pen of `session` that `args` names follows from now on. The
-- best one is not kept as a choice: a better one that comes takes its place.
local function choose(session: Session, args: Context.ActionArgs): Context.ActionResult
	local companion = companions[session]
	if companion == nil then
		return Result.fail("not_ready")
	end
	local pen = ctx.Pen.entriesOf(session)
	local key = CompanionRules.keyOf({ species = args.species, mutation = args.mutation })
	if CompanionRules.find(pen, key) == nil then
		return Result.fail("no_such_beast")
	end
	local best = CompanionRules.best(pen)
	companion.chosen = if best and CompanionRules.keyOf(best) == key then BEST else key
	showFollower(session)
	return Result.ok(true)
end

-- Stores dependencies. Must not yield.
function Companions.init(context: ServerContext)
	ctx = context
end

-- Follows the pen, the trips, the cart and the training of every session as it gets ready, the ones already
-- ready included, and answers SetCompanion.
function Companions.start()
	connections:Connect(ctx.PlayerSession.SessionReady, opened)
	connections:Connect(ctx.PlayerSession.SessionClosing, function(session: Session)
		companions[session] = nil
	end)
	connections:Connect(ctx.Pen.PenChanged, showFollower)
	connections:Connect(ctx.Trip.TripStarted, showMood)
	connections:Connect(ctx.Trip.TripEnded, showMood)
	connections:Connect(ctx.Trip.BeastDelivered, delivered)
	connections:Connect(ctx.Carts.CartChanged, showMood)
	connections:Connect(ctx.Treadmill.TrainingChanged, showMood)
	for _, session in ctx.PlayerSession.all() do
		opened(session)
	end
	ctx.NetRouter.handle("SetCompanion", choose)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.CompanionsService = Companions

return service
