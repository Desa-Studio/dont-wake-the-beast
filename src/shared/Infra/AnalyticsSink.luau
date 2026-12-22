--!strict
-- AnalyticsSink: where the events of the game go (decision D91): AnalyticsService in a published
-- server, the log in Studio, which sends nothing. A skeleton until R001-T080: both drop them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(ReplicatedStorage.Shared.Types.Analytics)

local AnalyticsSink = {}

local function drop(_player: Player, _event: Analytics.Event) end

-- Returns the sink of a published server.
function AnalyticsSink.live(): Analytics.Sink
	return table.freeze({ send = drop })
end

-- Returns the sink of Studio.
function AnalyticsSink.studio(): Analytics.Sink
	return table.freeze({ send = drop })
end

return AnalyticsSink
