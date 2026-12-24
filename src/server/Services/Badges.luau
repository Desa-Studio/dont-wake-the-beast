--!strict
-- Badges: gives the badges of Roblox (spec 007, I1). A peer asks for one with `award`; those that come
-- from what the profile holds this module sees itself, with Rules/BadgeRules, after each thing that may
-- earn one and when a player enters. Asking only queues: one loop talks to Roblox, in a thread per
-- player, so nobody waits and nothing that fails there reaches the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Badges)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local BadgeRules = require(ReplicatedStorage.Shared.Rules.BadgeRules)
local Badge = require(ReplicatedStorage.Shared.Types.Badge)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type BadgeName = Badge.BadgeName
type Session = Context.Session

-- The badges of one player: those asked for, whatever became of them; those still to give, in order;
-- those Roblox says they have, nil until it was asked; how often the first of the queue failed; when
-- the next try goes; and whether a thread is at it.
type Entry = {
	asked: { [BadgeName]: boolean },
	queue: { BadgeName },
	owned: { [BadgeName]: boolean }?,
	failures: number,
	readyAt: number,
	isBusy: boolean,
}

local SCOPE = "Badges"

local Badges = {}

Badges.name = "Badges"

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- Who did something that may earn a badge since the last look. They are looked at in the next frame: by
-- then every module heard of it, whatever the order.
local doers: { [Session]: boolean } = {}
-- One entry per player who was asked a badge for, until they leave.
local entries: { [Session]: Entry } = {}

-- The entry of the player of `session`, made on the first badge.
local function entryOf(session: Session): Entry
	local known = entries[session]
	if known then
		return known
	end
	local entry: Entry = {
		asked = {},
		queue = {},
		owned = nil,
		failures = 0,
		readyAt = 0,
		isBusy = false,
	}
	entries[session] = entry
	return entry
end

-- Which badges the player of `session` has. When Roblox does not say, none: it refuses one they have.
local function readOwned(session: Session, desk: Badge.Desk): { [BadgeName]: boolean }
	local owned: { [BadgeName]: boolean } = {}
	local ok, names = pcall(desk.ownedOf, session.userId)
	if not ok then
		Log.count(SCOPE, "read_failed")
		return owned
	end
	for _, name in names do
		owned[name] = true
	end
	return owned
end

-- Notes that Roblox failed to give the first badge of the queue: it goes again after RetrySeconds, and
-- after Attempts it waits for the next time the player enters.
local function failed(entry: Entry, reason: unknown)
	entry.failures += 1
	entry.readyAt = ctx.deps.clock() + Config.RetrySeconds
	Log.count(SCOPE, "award_failed")
	if entry.failures >= Config.Attempts then
		entry.failures = 0
		local name = table.remove(entry.queue, 1)
		Log.warn(SCOPE, `could not give the badge {tostring(name)}: {tostring(reason)}`)
	end
end

-- Gives the player of `session` the badges of their queue, one after the other, until it ends, one
-- fails or they leave. Yields.
local function serve(session: Session, entry: Entry, desk: Badge.Desk)
	local owned = entry.owned or readOwned(session, desk)
	entry.owned = owned
	while entries[session] == entry do
		local name = entry.queue[1]
		if name == nil then
			break
		end
		if not owned[name] then
			local ok, answer = pcall(desk.award, session.userId, name)
			if not ok then
				failed(entry, answer)
				break
			elseif not answer then
				Log.count(SCOPE, "not_awarded")
			end
			owned[name] = true
		end
		entry.failures = 0
		table.remove(entry.queue, 1)
	end
	entry.isBusy = false
end

-- Asks for every badge that the player of `session` earned with what they have now.
local function look(session: Session)
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return
	end
	local earned = BadgeRules.earned({
		collection = profile.collection,
		rebirths = ctx.Rebirth.rebirthsOf(session),
		biomes = ctx.Biomes.ownedOf(session),
		isPenFull = ctx.Pen.countOf(session) >= ctx.Pen.capacityOf(session),
	})
	for _, name in earned do
		Badges.award(session, name)
	end
end

local function noteDoer(session: Session)
	doers[session] = true
end

-- The one loop of the module: looks at who did something, and starts the thread of whoever has a badge to
-- receive and none at it.
local function tick()
	local desk = ctx.deps.badges
	if desk == nil then
		return
	end
	for session in doers do
		doers[session] = nil
		look(session)
	end
	local now = ctx.deps.clock()
	for session, entry in entries do
		if #entry.queue > 0 and not entry.isBusy and now >= entry.readyAt then
			entry.isBusy = true
			task.spawn(serve, session, entry, desk)
		end
	end
end

-- Stores dependencies. Must not yield.
function Badges.init(context: Context.ServerContext)
	ctx = context
end

-- Follows what earns badges and the sessions that become ready, the ones already ready included, and
-- starts the loop.
function Badges.start()
	connections:Connect(ctx.PlayerSession.SessionReady, noteDoer)
	connections:Connect(ctx.Collection.Noted, noteDoer)
	connections:Connect(ctx.Rebirth.Rebirthed, noteDoer)
	connections:Connect(ctx.Biomes.BiomeOpened, noteDoer)
	connections:Connect(ctx.Pen.PenChanged, noteDoer)
	connections:Connect(ctx.PlayerSession.SessionClosing, function(session: Session)
		doers[session] = nil
		entries[session] = nil
	end)
	connections:Connect(ctx.deps.frame, tick)
	for _, session in ctx.PlayerSession.all() do
		noteDoer(session)
	end
end

-- Queues the badge `name` for the player of `session`, unless it was asked for already. Never yields and
-- never throws; a badge Roblox does not have yet, or a player who is leaving, changes nothing.
function Badges.award(session: Session, name: BadgeName)
	local desk = ctx.deps.badges
	if desk == nil or session.state == "closing" or not table.find(Badge.Names, name) then
		return
	elseif not desk.exists(name) then
		return
	end
	local entry = entryOf(session)
	if not entry.asked[name] then
		entry.asked[name] = true
		table.insert(entry.queue, name)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.BadgesService = Badges

return service
