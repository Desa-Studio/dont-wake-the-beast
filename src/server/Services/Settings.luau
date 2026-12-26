--!strict
-- Settings: owns `profile.settings`: whether the sound and the music play, how many effects show (decision
-- D98), whether the player wears their pajamas (spec 012, AL) and whether their device vibrates (spec 013). It publishes them all under `settings` and
-- answers SetSettings, which brings only what the player changed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Result = require(ReplicatedStorage.Shared.Types.Result)

type ServerContext = Context.ServerContext
type Session = Context.Session

local changed: Packages.Signal<Session> = Signal.new()

local Settings = {}

Settings.name = "Settings"

-- Fires after a player changed some of their settings.
Settings.Changed = changed

local ctx: ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()

-- Tells the client of `session` its settings, once its profile is there. The table never changes
-- inside: each change puts a new one in its place.
local function publish(session: Session)
	local profile = session.profile
	if session.state == "ready" and profile then
		ctx.PlayerStateSync.set(session, "settings", profile.settings)
	end
end

-- Puts the settings `changes` names over those the player of `session` has. It asks for no save: the
-- profile is saved when the player leaves, and one asked for here would hold back the next one of
-- their coins and beasts (decision D75).
local function change(session: Session, changes: Context.ActionArgs): Result.Result<boolean>
	local profile = session.profile
	if session.state ~= "ready" or profile == nil then
		return Result.fail("not_ready")
	end
	-- Reason: `changes` holds some of the fields of the settings, as the schema of the action checked.
	local merged = table.clone(profile.settings) :: any
	for field, value in changes do
		merged[field] = value
	end
	profile.settings = merged
	publish(session)
	changed:Fire(session)
	return Result.ok(true)
end

-- Stores dependencies. Must not yield.
function Settings.init(context: ServerContext)
	ctx = context
end

-- Follows the sessions that become ready, the ones already ready included, and answers SetSettings.
function Settings.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
	ctx.NetRouter.handle("SetSettings", change)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.SettingsService = Settings

return service
