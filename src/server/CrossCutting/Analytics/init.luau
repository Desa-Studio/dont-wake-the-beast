--!strict
-- Analytics: turns what happens in the game into the events of Rules/AnalyticsMap and hands them to
-- `deps.analytics` (decision D91). It only listens: the domain does not know it, and a sink that
-- fails or never answers changes nothing for a player. The habits of a player are in Habits, and how they leave in
-- Leaving; no player sends more than their share of what Roblox takes. The plate pays twice per second, so the
-- collects of each player are added up and one event carries BatchSeconds of them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Analytics)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local AnalyticsMap = require(ReplicatedStorage.Shared.Rules.AnalyticsMap)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local AnalyticsTypes = require(ReplicatedStorage.Shared.Types.Analytics)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Trip = require(ReplicatedStorage.Shared.Types.Trip)

local Habits = require(script.Habits)
local Leaving = require(script.Leaving)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- The collects of one player not sent yet: their coins, the balance after the last one and when
-- the first one was.
type Batch = { read amount: number, read balance: number, read since: number }

local SCOPE = "Analytics"
local MINUTE = 60
-- Reason: a record with a field per worth; read here by one of them.
local MOST: { [AnalyticsTypes.Worth]: number } = Config.MostPerMinute :: any

local Analytics = {}

Analytics.name = "Analytics"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local batches: { [Session]: Batch } = {}
-- When each player sent each event of the last minute, the oldest first.
-- Reason: as in `biomes`.
local sentAt: { [Session]: { number } } = setmetatable({}, { __mode = "k" }) :: any
-- The biome of the beast each player loaded last. A trip can end after SessionClosing, when the
-- player leaves with cargo, so nothing here says when to forget a session: its key is weak.
-- Reason: setmetatable returns a type of its own; this is read as a plain table.
local biomes: { [Session]: string } = setmetatable({}, { __mode = "k" }) :: any

local function deliver(sink: AnalyticsTypes.Sink, player: Player, event: AnalyticsTypes.Event)
	if not pcall(sink.send, player, event) then
		Log.count(SCOPE, "send_failed")
	end
end

-- Counts one more event of the player of `session`, of that `worth`; false, and it does not count, when they sent as
-- many as that in the last minute.
local function takeShare(session: Session, worth: AnalyticsTypes.Worth): boolean
	local now, times = ctx.deps.clock(), sentAt[session] or {}
	sentAt[session] = times
	while times[1] and now - times[1] >= MINUTE do
		table.remove(times, 1)
	end
	if #times >= MOST[worth] then
		Log.count(SCOPE, "over_share")
		return false
	end
	table.insert(times, now)
	return true
end

-- Hands `event` of the player of `session` to the sink, if there is one, in a thread of its own:
-- whoever calls does not wait for it.
local function send(session: Session, event: AnalyticsTypes.Event?)
	local sink = ctx.deps.analytics
	if sink and event and takeShare(session, AnalyticsMap.worthOf(event)) then
		task.spawn(deliver, sink, session.player, event)
	end
end

-- Sends the collects of `session` that are waiting, if any.
local function flush(session: Session)
	local batch = batches[session]
	if batch then
		batches[session] = nil
		send(session, AnalyticsMap.economy("collect", batch.amount, batch.balance))
	end
end

-- The one loop of the module: sends each batch BatchSeconds after its first collect, or now if its
-- session is over. That is how the close of the server shows here: the store ends every profile
-- (PlayerSession.markEnded), and Roblox does not promise that PlayerRemoving follows for everybody.
local function check()
	local now = ctx.deps.clock()
	debug.profilebegin(SCOPE)
	for session, batch in batches do
		if session.state ~= "ready" or now - batch.since >= Config.BatchSeconds then
			flush(session)
		end
	end
	Habits.look()
	debug.profileend()
end

local function coinsChanged(
	session: Session,
	delta: number,
	reason: Economy.CoinReason,
	balance: number
)
	if reason ~= "collect" then
		-- A rebirth takes every coin: the collects before it go first, with the balance they left.
		if reason == "rebirth" then
			flush(session)
		end
		send(session, AnalyticsMap.economy(reason, delta, balance))
		return
	end
	local batch = batches[session]
	batches[session] = {
		amount = (if batch then batch.amount else 0) + delta,
		balance = balance,
		since = if batch then batch.since else ctx.deps.clock(),
	}
end

local function loaded(session: Session, beastId: string)
	local beast = ctx.Beasts.get(beastId)
	if beast then
		-- A stray counts where it was caught, which its species does not say.
		biomes[session] = beast.stray or BeastRegistry.get(beast.species).biome
	end
end

-- Stores dependencies. Must not yield.
function Analytics.init(context: ServerContext)
	ctx = context
end

-- Listens to the tutorial, the coins, the trips, the rebirths, the habits and who leaves, and starts the loop that sends
-- the collects.
function Analytics.start()
	connections:Connect(ctx.Tutorial.StepDone, function(session: Session, done: number)
		send(session, AnalyticsMap.step(done))
		send(session, Leaving.step(session, done))
	end)
	connections:Connect(ctx.Wallet.CoinsChanged, coinsChanged)
	Leaving.start(ctx, connections)
	Habits.start(ctx, connections, send)
	connections:Connect(ctx.PlayerSession.SessionClosing, function(session: Session)
		send(session, Leaving.of(session))
		flush(session)
	end)
	connections:Connect(ctx.Trip.BeastLoaded, loaded)
	connections:Connect(ctx.Trip.BeastEscaped, function(session: Session)
		send(session, AnalyticsMap.breakout(biomes[session]))
	end)
	connections:Connect(
		ctx.Trip.TripEnded,
		function(session: Session, reason: Trip.EndReason, hits: number)
			send(session, AnalyticsMap.tripEnd(reason, biomes[session], hits))
		end
	)
	connections:Connect(ctx.Rebirth.Rebirthed, function(session: Session, number: number)
		send(session, AnalyticsMap.rebirth(number))
	end)
	connections:Connect(ctx.deps.frame, check)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.AnalyticsService = Analytics

return service
