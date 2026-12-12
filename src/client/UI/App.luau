--!strict
-- App: mounts the screens and feeds them the read-only client state.
-- Skeleton: only the lifecycle so far; R001-T018 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ClientContext = Context.ClientContext

local App = {}

App.name = "App"

-- Stores dependencies and creates state. Must not yield.
function App.init(_ctx: ClientContext) end

-- Connects events and starts loops.
function App.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local app: Context.AppInterface = App

return app
