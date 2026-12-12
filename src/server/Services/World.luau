--!strict
-- World: builds the map and gives each player a plot.
-- Skeleton: only the lifecycle so far; R001-T015 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

local World = {}

World.name = "World"

-- Stores dependencies and creates state. Must not yield.
function World.init(_ctx: ServerContext) end

-- Connects events and starts loops.
function World.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WorldService = World

return service
