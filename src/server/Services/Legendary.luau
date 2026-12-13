--!strict
-- Legendary: one Legendary beast alive at a time, in a biome picked at random, every 600 to 900 s
-- (decision D81). The only module that will publish the `legendary` key. A skeleton until
-- R001-T067: none is alive and none can spawn.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

local Legendary = {}

Legendary.name = "Legendary"

-- Stores dependencies and creates state. Must not yield. Nothing to store yet.
function Legendary.init(_context: Context.ServerContext) end

-- Nothing to start until R001-T067.
function Legendary.start() end

-- The id of the Legendary alive, or nil; nil for now.
function Legendary.current(): string?
	return nil
end

-- Spawns the next Legendary now and returns its id; nil when it cannot, which is always for now.
function Legendary.spawnNow(): string?
	return nil
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.LegendaryService = Legendary

return service
