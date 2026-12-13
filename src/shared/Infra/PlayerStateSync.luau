--!strict
-- PlayerStateSync: the server's replica of each player's own state towards that player's client.
-- A service sets a key; one loop sends each player the keys that changed, through the State remote.
-- It boots with the server's modules (src/server/Main.server.luau) and the services reach it as
-- `ctx.PlayerStateSync`, so a library can take its place behind the same interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(script.Parent.Parent.Types.Context)
local Log = require(script.Parent.Log)
local StateKeys = require(script.Parent.StateKeys)

type ServerContext = Context.ServerContext
type Session = Context.Session
type StateMessage = Context.StateMessage

-- What is kept for one session.
type Entry = {
	values: { [string]: unknown },
	-- The keys whose value the client does not have yet.
	changed: { [string]: true },
	-- The keys the transport refused on their last attempt; one is reported when it starts failing.
	failing: { [string]: true },
	-- When the last message left, on the clock `flush` is called with.
	sentAt: number?,
}

local SCOPE = "PlayerStateSync"
-- Seconds that pass, at least, between two messages to the same player.
local SEND_INTERVAL = 0.1

local PlayerStateSync = {}

PlayerStateSync.name = "PlayerStateSync"

local send: (player: Player, payload: unknown) -> ()
local clock: () -> number
local frame: Context.FrameSignal
local connections = Trove.new()
local entries: { [Session]: Entry } = {}

-- Returns what is kept for `session`, creating it on the session's first key.
local function entryOf(session: Session): Entry
	local known = entries[session]
	if known then
		return known
	end
	local entry: Entry = { values = {}, changed = {}, failing = {}, sentAt = nil }
	entries[session] = entry
	-- Per-player state hangs from the session: its trove drops this when the player leaves.
	session.trove:Add(function()
		entries[session] = nil
	end)
	return entry
end

-- Builds the message with the current value of each of `keys` of `entry`.
local function messageOf(entry: Entry, keys: { [string]: true }): StateMessage
	local values: { [string]: unknown } = {}
	local cleared: { string } = {}
	for key in keys do
		local value = entry.values[key]
		if value == nil then
			table.insert(cleared, key)
		else
			values[key] = value
		end
	end
	return { values = values, cleared = cleared }
end

-- Sends `message` to the player of `session` and returns what the transport raised, or nil.
-- The transport throws on a value it cannot send; that must not cost the other players their
-- state, so the failure stops here.
local function trySend(session: Session, message: StateMessage): string?
	local sent, problem = pcall(send, session.player, message)
	return if sent then nil else tostring(problem)
end

-- Sends `session` the keys of `entry` that changed. When the transport refuses the message, each
-- key goes in a message of its own: the ones that pass arrive, and each one that fails stays
-- changed, so the next flush tries it again (closes the gap of decision D48).
local function sendChanges(session: Session, entry: Entry, now: number)
	entry.sentAt = now
	local problem = trySend(session, messageOf(entry, entry.changed))
	if not problem then
		table.clear(entry.changed)
		table.clear(entry.failing)
		return
	end
	local keys: { string } = {}
	for key in entry.changed do
		table.insert(keys, key)
	end
	for _, key in keys do
		-- A message of one key already failed as itself.
		local keyProblem = if #keys == 1
			then problem
			else trySend(session, messageOf(entry, { [key] = true }))
		if not keyProblem then
			entry.changed[key] = nil
			entry.failing[key] = nil
		elseif not entry.failing[key] then
			-- Retried on every flush that is due: a run of failures is one problem, told once.
			entry.failing[key] = true
			Log.count(SCOPE, "send_failed")
			Log.warn(SCOPE, `the key "{key}" of {session.userId} was not sent: {keyProblem}`)
		end
	end
end

-- Stores the server's end of the wire, the clock and the frame signal. Must not yield.
function PlayerStateSync.init(ctx: ServerContext)
	send = ctx.deps.net.sendState
	clock = ctx.deps.clock
	frame = ctx.deps.frame
end

-- Starts the one loop that sends the changes, once per frame.
function PlayerStateSync.start()
	connections:Connect(frame, function()
		PlayerStateSync.flush(clock())
	end)
end

-- Sets `key` of the state of the session's player; the next flush sends it. `nil` clears the key.
-- Throws on a key that is not in StateKeys.
function PlayerStateSync.set(session: Session, key: string, value: unknown)
	if not table.find(StateKeys, key) then
		error(`PlayerStateSync: the key "{key}" is not declared in Infra/StateKeys`, 2)
	end
	-- Nothing is left to tell a player who is leaving, and nothing may be kept for them: the
	-- trove that would drop it may be gone already.
	if session.state == "closing" then
		return
	end
	local entry = entryOf(session)
	-- A table may have changed inside since it was set, so setting it again always counts.
	if entry.values[key] == value and type(value) ~= "table" then
		return
	end
	entry.values[key] = value
	entry.changed[key] = true
end

-- Marks every key of the session as changed, so that the next flush sends its whole state again.
function PlayerStateSync.snapshot(session: Session)
	local entry = entries[session]
	if not entry then
		return
	end
	for key in entry.values do
		entry.changed[key] = true
	end
end

-- Sends each ready player the keys of their own state that changed, at most one message every
-- SEND_INTERVAL seconds per player. `now` is the time on a clock that only moves forward.
-- Nothing leaves before the session is ready, so the first message carries every key set so far:
-- the client starts from a full snapshot.
function PlayerStateSync.flush(now: number)
	debug.profilebegin("PlayerStateSync")
	for session, entry in entries do
		local sentAt = entry.sentAt
		local isDue = sentAt == nil or now - sentAt >= SEND_INTERVAL
		if isDue and session.state == "ready" and next(entry.changed) ~= nil then
			sendChanges(session, entry, now)
		end
	end
	debug.profileend()
end

-- Checked here so that a drift from the interface the services see fails in this file.
local module: Context.PlayerStateSync = PlayerStateSync

return module
