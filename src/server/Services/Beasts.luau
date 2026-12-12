--!strict
-- Beasts: owns every beast that lives in the server and its state.
-- Skeleton: only the lifecycle so far; R001-T019 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

local Beasts = {}

Beasts.name = "Beasts"

-- Stores dependencies and creates state. Must not yield.
function Beasts.init(_ctx: ServerContext) end

-- Connects events and starts loops.
function Beasts.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.BeastsService = Beasts

return service
