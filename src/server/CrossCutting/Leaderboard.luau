--!strict
-- Leaderboard: feeds Roblox's own list of players (decision D140). `Here` shows the Speed and the
-- rebirths of now; `Friends` and `Global` read the best Speed each player ever had, which this module
-- keeps in `deps.bestSpeeds` and which only goes up. It only listens: the domain does not know it, and
-- a store that fails or never answers is counted and changes nothing for a player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Leaderboard)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local LeaderboardRules = require(ReplicatedStorage.Shared.Rules.LeaderboardRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session

-- The best Speed seen of one player here, the one the store is known to hold (nil until it answers)
-- and when it was last asked to keep one.
type Entry = { best: number, stored: number?, askedAt: number }

local SCOPE = "Leaderboard"

local Leaderboard = {}

Leaderboard.name = "Leaderboard"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- One entry per player with a loaded profile, until they leave.
local entries: { [Session]: Entry } = {}
-- When each request without an answer was made. The key is the request, a table of its own.
local waiting: { [{}]: number } = {}
local lastLook = 0

-- Asks the store to keep the best Speed of `session`, in a thread of its own: nobody waits for it. No
-- BindToClose waits for it either: what a closing server does not get to write is in the profile, and
-- goes to the store when the player enters again. A Speed that a rebirth took is not there, so that one
-- is written at the rebirth.
local function save(session: Session, entry: Entry)
	local store = ctx.deps.bestSpeeds
	if store == nil then
		return
	end
	local request = {}
	entry.askedAt = ctx.deps.clock()
	waiting[request] = entry.askedAt
	task.spawn(function()
		local key = string.format(Config.KeyFormat, session.userId)
		local ok, kept = pcall(store.raise, key, entry.best)
		waiting[request] = nil
		if ok then
			entry.stored = math.max(entry.stored or 0, kept)
		else
			Log.count(SCOPE, "store_failed")
		end
	end)
end

local function hasNews(entry: Entry): boolean
	return entry.stored == nil or entry.best > entry.stored
end

-- Notes the Speed `session` has now, if it is their best one, and shows it in the list.
local function look(session: Session)
	local entry = entries[session]
	if entry == nil then
		return
	end
	local speed = LeaderboardRules.score(ctx.Treadmill.speedOf(session))
	entry.best = math.max(entry.best, speed)
	local showStats = ctx.deps.showStats
	if showStats then
		showStats(session.player, speed, ctx.Rebirth.rebirthsOf(session))
	end
end

-- A rebirth took the Speed: shows it, and saves at once a best one the store does not have, which from
-- now on is only here.
local function onRebirth(session: Session)
	look(session)
	local entry = entries[session]
	if entry and hasNews(entry) then
		save(session, entry)
	end
end

-- The player leaves, or the store ended their profile: saves what is left and forgets them. The Speed
-- of a training in progress is already in the profile (Treadmill credits it at SessionClosing).
local function close(session: Session)
	local entry = entries[session]
	if entry == nil then
		return
	end
	entries[session] = nil
	entry.best = math.max(entry.best, LeaderboardRules.score(ctx.Treadmill.speedOf(session)))
	if hasNews(entry) then
		save(session, entry)
	end
end

local function open(session: Session)
	if session.state ~= "ready" or entries[session] then
		return
	end
	local entry: Entry = { best = 0, stored = nil, askedAt = 0 }
	entries[session] = entry
	session.trove:Add(function()
		close(session)
	end)
	look(session)
	save(session, entry)
end

-- Counts and forgets the requests that ran out of time.
local function dropSilent(now: number)
	for request, askedAt in waiting do
		if now - askedAt >= Config.AnswerSeconds then
			waiting[request] = nil
			Log.count(SCOPE, "store_silent")
		end
	end
end

-- The one loop of the module. A session the store ended is closed on the next frame: a closing server
-- has no time to lose. The rest goes every ShowSeconds.
local function tick()
	local now = ctx.deps.clock()
	debug.profilebegin(SCOPE)
	for session in entries do
		if session.state ~= "ready" then
			close(session)
		end
	end
	if now - lastLook >= Config.ShowSeconds then
		lastLook = now
		for session, entry in entries do
			look(session)
			if now - entry.askedAt >= Config.SaveSeconds and hasNews(entry) then
				save(session, entry)
			end
		end
		dropSilent(now)
	end
	debug.profileend()
end

-- Stores dependencies. Must not yield.
function Leaderboard.init(context: ServerContext)
	ctx = context
end

-- Follows every player with a loaded profile, the ones already ready included, and starts the loop.
-- A rebirth takes the Speed away and is refused while the player trains, so looking when they get off
-- the treadmill is enough not to miss what they had.
function Leaderboard.start()
	lastLook = ctx.deps.clock()
	connections:Connect(ctx.PlayerSession.SessionReady, open)
	connections:Connect(ctx.Treadmill.TrainingChanged, look)
	connections:Connect(ctx.Rebirth.Rebirthed, onRebirth)
	connections:Connect(ctx.deps.frame, tick)
	for _, session in ctx.PlayerSession.all() do
		open(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.LeaderboardService = Leaderboard

return service
