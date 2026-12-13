--!strict
-- PlayerInput: puts the game's input actions (Infra/GameActions) under every player, once per
-- session, and takes them away with it. Server Authority reads a player's input from the actions
-- under that Player, and only from actions the server made (decision D61). It publishes no facts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local GameActions = require(ReplicatedStorage.Shared.Infra.GameActions)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session

local PlayerInput = {}

PlayerInput.name = "PlayerInput"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Builds the actions of `session` under its player; the session's trove destroys them.
local function give(session: Session)
	local ownerOf = ctx.deps.inputOwnerOf
	if ownerOf == nil then
		return
	end
	local context = session.trove:Add(GameActions.build())
	context.Parent = ownerOf(session.player)
end

-- Stores dependencies. Must not yield.
function PlayerInput.init(context: ServerContext)
	ctx = context
end

-- Gives the actions to every open session and to each one that opens.
function PlayerInput.start()
	connections:Add(ctx.PlayerSession.observe(give))
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PlayerInputService = PlayerInput

return service
