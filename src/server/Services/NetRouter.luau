--!strict
-- NetRouter: validates every client action and routes it to its handler.
-- Skeleton: only the lifecycle so far; R001-T011 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

local NetRouter = {}

NetRouter.name = "NetRouter"

-- Stores dependencies and creates state. Must not yield.
function NetRouter.init(_ctx: ServerContext) end

-- Connects events and starts loops.
function NetRouter.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.NetRouterService = NetRouter

return service
