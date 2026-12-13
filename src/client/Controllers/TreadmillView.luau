--!strict
-- TreadmillView: draws each treadmill's belt moving and the player who trains on it running in
-- place (conflict C12 of plan-s4.md). Until R001-T054 fills it, it is a skeleton: it draws nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local TreadmillView = {}

TreadmillView.name = "TreadmillView"

-- Stores dependencies and creates state. Must not yield.
function TreadmillView.init(_context: ClientContext) end

-- Connects events and starts loops.
function TreadmillView.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.TreadmillViewController = TreadmillView

return controller
