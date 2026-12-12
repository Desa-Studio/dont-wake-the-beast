--!strict
-- PlayerSession: owns the session of every player in the server and publishes when one opens,
-- becomes ready and closes. Everything that is per player hangs from its session's trove.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local sessionAdded: Signal<Session> = Signal.new()
local sessionReady: Signal<Session> = Signal.new()
local sessionClosing: Signal<Session> = Signal.new()

local PlayerSession = {}

PlayerSession.name = "PlayerSession"

-- A player entered the server; the session is still loading.
PlayerSession.SessionAdded = sessionAdded
-- The profile is loaded and the session can play. Fired by Persistence, which loads it.
PlayerSession.SessionReady = sessionReady
-- The player is leaving; the session's trove is destroyed right after the listeners run.
PlayerSession.SessionClosing = sessionClosing

local players: Players
local connections = Trove.new()
local sessions: { [Player]: Session } = {}

local function open(player: Player)
	-- With deferred signals, PlayerAdded can arrive for a player that `start` already picked up.
	if sessions[player] then
		return
	end
	local session: Session = {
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
	session.trove:Destroy()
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

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PlayerSessionService = PlayerSession

return service
