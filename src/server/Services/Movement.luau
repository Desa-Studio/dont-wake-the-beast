--!strict
-- Movement: knows where each player is and how fast the player may go.
-- Skeleton: only the lifecycle so far; R001-T014 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

local Movement = {}

Movement.name = "Movement"

-- Stores dependencies and creates state. Must not yield.
function Movement.init(_ctx: ServerContext) end

-- Connects events and starts loops.
function Movement.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.MovementService = Movement

return service
