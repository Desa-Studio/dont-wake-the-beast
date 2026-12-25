--!strict
-- Switches: what the team may turn off or turn down with the game running (spec 011, AD): the mother, the night
-- peddler and the Dream Bed; and to turn on, the Golden Hour (spec 012, AS). It reads them from the live config through `deps.switches`, for the services to go
-- by, and tells each player what is off, under the key `switchedOff`: a client hears of it and never says it. Until the
-- live config answers, everything is as the game comes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Switches)
local LiveReader = require(ReplicatedStorage.Shared.Infra.LiveReader)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local SwitchRules = require(ReplicatedStorage.Shared.Rules.SwitchRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Types = require(ReplicatedStorage.Shared.Types.Switches)

type Session = Context.Session

local SCOPE = "Switches"
local KEY = "switchedOff"

local changed: Packages.Signal<> = Signal.new()

local Switches = {}

Switches.name = SCOPE

-- Fires after the live config was read, with whatever it said.
Switches.Changed = changed

local ctx: Context.ServerContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local current: Types.Values = SwitchRules.Factory

local function publish(session: Session)
	ctx.PlayerStateSync.set(session, KEY, SwitchRules.offOf(current))
end

-- Takes what the live config holds, tells every player and then the services.
local function take(raw: unknown)
	local values, problems = SwitchRules.read(raw, current)
	current = values
	for _, problem in problems do
		Log.count(SCOPE, "bad_switch")
		Log.warn(SCOPE, problem)
	end
	for _, session in ctx.PlayerSession.all() do
		publish(session)
	end
	changed:Fire()
end

-- Stores dependencies. Must not yield.
function Switches.init(context: Context.ServerContext)
	ctx = context
end

-- Follows the live config, if there is one, and tells who gets ready what is off.
function Switches.start()
	connections:Connect(ctx.PlayerSession.SessionReady, publish)
	local source = ctx.deps.switches
	if source then
		LiveReader.follow(connections, {
			scope = SCOPE,
			source = source,
			clock = ctx.deps.clock,
			frame = ctx.deps.frame,
			retrySeconds = Config.RetrySeconds,
			onRead = take,
		})
	end
end

-- What is on now.
function Switches.values(): Types.Values
	return current
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.SwitchesService = Switches

return service
