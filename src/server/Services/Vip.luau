--!strict
-- Vip: puts the tag of the VIP pass on the player who has it, for every client to show it in the
-- chat. A skeleton until R001-T078, and it stays one if the cut `vip` leaves the pass out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

local Vip = {}

Vip.name = "Vip"

-- Stores dependencies. Must not yield.
function Vip.init(_context: Context.ServerContext) end

function Vip.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.VipService = Vip

return service
