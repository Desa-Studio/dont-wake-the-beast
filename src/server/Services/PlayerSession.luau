--!strict
-- PlayerSession: owns the session of every player in the server and publishes when one opens,
-- becomes ready and closes. Everything that is per player hangs from its session's trove.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "PlayerSession"

-- A session as its owner holds it. The peers see it as Context.Session, where `profile` and
-- `state` are read-only: this module is the only one that writes them.
type OwnedSession = {
	read player: Player,
	read userId: number,
	read trove: Packages.Trove,
	profile: Profile.Profile?,
	state: Context.SessionState,
}

local sessionAdded: Signal<Session> = Signal.new()
local sessionReady: Signal<Session> = Signal.new()
local sessionClosing: Signal<Session> = Signal.new()

local PlayerSession = {}

PlayerSession.name = "PlayerSession"

-- A player entered the server; the session is still loading. It does not fire again for a
-- listener that connects later: a module that needs every session uses `observe`.
PlayerSession.SessionAdded = sessionAdded
-- The profile is loaded and the session can play. Fired by `markReady`, and by nothing else.
PlayerSession.SessionReady = sessionReady
-- The player is leaving; the session's trove is destroyed right after the listeners run.
PlayerSession.SessionClosing = sessionClosing

local players: Players
local connections = Trove.new()
local sessions: { [Player]: OwnedSession } = {}

local function open(player: Player)
	-- With deferred signals, PlayerAdded can arrive for a player that `start` already picked up.
	if sessions[player] then
		return
	end
	local session: OwnedSession = {
		player = player,
		userId = player.UserId,
		trove = Trove.new(),
		profile = nil,
		state = "loading",
	}
	sessions[player] = session
	sessionAdded:Fire(session)
end

local function close(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	session.state = "closing"
	sessionClosing:Fire(session)
	sessions[player] = nil
	-- A cleanup that throws stops the ones after it (Trove does not go on); the session is closed
	-- all the same, and the failure is counted so that it shows.
	local ok, failure = pcall(session.trove.Destroy, session.trove)
	if not ok then
		Log.count(SCOPE, "cleanup_failed")
		Log.warn(SCOPE, `a cleanup of user {session.userId} failed: {tostring(failure)}`)
	end
end

-- Stores the players service. Must not yield.
function PlayerSession.init(ctx: ServerContext)
	players = ctx.deps.players
end

-- Opens a session for every player already in the server and follows joins and leaves.
function PlayerSession.start()
	connections:Connect(players.PlayerAdded, open)
	connections:Connect(players.PlayerRemoving, close)
	for _, player in players:GetPlayers() do
		open(player)
	end
end

-- Returns the session of `player`, or nil once the player has left.
function PlayerSession.get(player: Player): Session?
	return sessions[player]
end

-- Returns every open session, in no particular order.
function PlayerSession.all(): { Session }
	local all = {}
	for _, session in sessions do
		table.insert(all, session)
	end
	return all
end

-- Calls `listener` with every open session and then with each one that opens, until the
-- connection it returns is disconnected. A module that needs every session calls this in its
-- `start`: PlayerSession starts first, so the players already in the server have their session
-- before any other module is listening to SessionAdded.
function PlayerSession.observe(listener: (session: Session) -> ()): Packages.Connection
	local connection = sessionAdded:Connect(listener)
	for _, session in PlayerSession.all() do
		-- In its own thread, as the signal runs it: a listener that waits or throws stops only itself.
		task.spawn(listener, session)
	end
	return connection
end

-- Hands `session` its loaded profile, moves it to ready and fires SessionReady. This is the only
-- way a session becomes ready. Returns false, and does nothing, when the session is no longer
-- loading or is not the open session of its player: a load that ends after the player left.
function PlayerSession.markReady(session: Session, profile: Profile.Profile): boolean
	local owned = sessions[session.player]
	if owned ~= session or owned.state ~= "loading" then
		return false
	end
	owned.profile = profile
	owned.state = "ready"
	sessionReady:Fire(owned)
	return true
end

-- Moves a ready `session` to closing while its player is still in the server, because the store
-- ended its profile session and nothing done from here on would be saved: the services that look
-- at the state stop writing for it (decision D68). It fires nothing; SessionClosing fires when the
-- player leaves. Does nothing to a session that is not ready or is not its player's open one.
function PlayerSession.markEnded(session: Session)
	local owned = sessions[session.player]
	if owned == session and owned.state == "ready" then
		owned.state = "closing"
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PlayerSessionService = PlayerSession

return service
