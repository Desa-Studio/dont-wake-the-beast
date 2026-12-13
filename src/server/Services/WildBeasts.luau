--!strict
-- WildBeasts: the wild beasts that pace across the strip of Canyon and ram whoever carries a load,
-- through Hazards.bump (decisions D80 and conflict C9). A skeleton until R001-T066.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

local WildBeasts = {}

WildBeasts.name = "WildBeasts"

-- Stores dependencies and creates state. Must not yield. Nothing to store yet.
function WildBeasts.init(_context: Context.ServerContext) end

-- Nothing to start until R001-T066.
function WildBeasts.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.WildBeastsService = WildBeasts

return service
