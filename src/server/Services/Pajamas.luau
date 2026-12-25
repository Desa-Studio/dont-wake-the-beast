--!strict
-- Pajamas: tells every client who wears the pajamas of the first rebirth (spec 012, AL): whoever did it and did
-- not turn them off in the settings. It says so on the Player and touches no character: each client dresses
-- them (Controllers/PajamasView), so that taking them off loses nothing of the avatar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Pajamas)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext
type Session = Context.Session

local Pajamas = {}

Pajamas.name = "Pajamas"

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Says whether the player of `session` wears them now, if that is news: a change goes to every client. Until
-- their profile comes it says nothing, so that nobody takes what they had for something new.
local function show(session: Session)
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return
	end
	local isWorn = profile.rebirths >= Config.Rebirths and profile.settings.pajamas
	if session.player:GetAttribute(Config.Attribute) ~= isWorn then
		session.player:SetAttribute(Config.Attribute, isWorn)
	end
end

-- Stores dependencies. Must not yield.
function Pajamas.init(context: ServerContext)
	ctx = context
end

-- Follows the rebirths and the settings of every session as it gets ready, the ones already ready included.
function Pajamas.start()
	connections:Connect(ctx.PlayerSession.SessionReady, show)
	connections:Connect(ctx.Rebirth.Rebirthed, show)
	connections:Connect(ctx.Settings.Changed, show)
	for _, session in ctx.PlayerSession.all() do
		show(session)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PajamasService = Pajamas

return service
