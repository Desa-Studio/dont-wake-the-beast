--!strict
-- Trip: owns what each player carries between the capture and the pen.
-- Skeleton: only the lifecycle so far; R001-T019 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ServerContext = Context.ServerContext

local Trip = {}

Trip.name = "Trip"

-- Stores dependencies and creates state. Must not yield.
function Trip.init(_ctx: ServerContext) end

-- Connects events and starts loops.
function Trip.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.TripService = Trip

return service
