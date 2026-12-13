--!strict
-- PenView: draws the beasts and the coins of the pens near the camera, and always the player's
-- own. Until R001-T041 fills it, it is a skeleton that draws nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local PenView = {}

PenView.name = "PenView"

-- Stores dependencies and creates state. Must not yield.
function PenView.init(_context: ClientContext) end

-- Connects events and starts loops.
function PenView.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PenViewController = PenView

return controller
