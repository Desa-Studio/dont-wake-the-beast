--!strict
-- Carry: follows what the player carries and asks the server to capture and deliver.
-- Skeleton: only the lifecycle so far; R001-T020 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ClientContext = Context.ClientContext

local Carry = {}

Carry.name = "Carry"

-- Stores dependencies and creates state. Must not yield.
function Carry.init(_ctx: ClientContext) end

-- Connects events and starts loops.
function Carry.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: Context.CarryController = Carry

return controller
