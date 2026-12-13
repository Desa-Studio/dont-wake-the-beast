--!strict
-- Effects: the cosmetic effects of the trip on this client, such as a bump or an escape. A
-- skeleton until R001-T032 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local Effects = {}

Effects.name = "Effects"

-- Stores dependencies and creates state. Must not yield. Nothing to store yet.
function Effects.init(_ctx: ClientContext) end

-- Connects events. Nothing to follow yet.
function Effects.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.EffectsController = Effects

return controller
