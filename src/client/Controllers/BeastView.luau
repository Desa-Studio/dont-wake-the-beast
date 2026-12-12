--!strict
-- BeastView: shows the beasts of the world and the one in the player's arms.
-- Skeleton: only the lifecycle so far; R001-T020 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ClientContext = Context.ClientContext

local BeastView = {}

BeastView.name = "BeastView"

-- Stores dependencies and creates state. Must not yield.
function BeastView.init(_ctx: ClientContext) end

-- Connects events and starts loops.
function BeastView.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: Context.BeastViewController = BeastView

return controller
