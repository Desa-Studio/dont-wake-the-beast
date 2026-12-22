--!strict
-- Analytics: turns what happens in the game into the events of Rules/AnalyticsMap and hands them to
-- `deps.analytics` (decision D91). It listens to the domain, which does not know it. A skeleton
-- until R001-T080: it sends nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

local Analytics = {}

Analytics.name = "Analytics"

-- Stores dependencies. Must not yield.
function Analytics.init(_context: Context.ServerContext) end

function Analytics.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.AnalyticsService = Analytics

return service
