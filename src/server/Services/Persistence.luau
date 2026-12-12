--!strict
-- Persistence: loads, saves and releases the profile of each session.
-- Skeleton: only the lifecycle so far; R001-T017 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

local Persistence = {}

Persistence.name = "Persistence"

-- Stores dependencies and creates state. Must not yield.
function Persistence.init(_ctx: ServerContext) end

-- Connects events and starts loops.
function Persistence.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PersistenceService = Persistence

return service
