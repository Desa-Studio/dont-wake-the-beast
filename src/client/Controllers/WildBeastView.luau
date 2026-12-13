--!strict
-- WildBeastView: draws each wild beast of Canyon pacing across its strip (conflict C9 of plan-s5.md).
-- Until R001-T066 fills it, it is a skeleton: it draws nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local WildBeastView = {}

WildBeastView.name = "WildBeastView"

-- Stores dependencies and creates state. Must not yield.
function WildBeastView.init(_context: ClientContext) end

-- Connects events and starts loops.
function WildBeastView.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.WildBeastViewController = WildBeastView

return controller
