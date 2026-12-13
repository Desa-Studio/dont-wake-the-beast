--!strict
-- CartView: draws each cart over the server's body of it, with its look and its shaking
-- (decisions D50 and D77). Until R001-T061 fills it, it is a skeleton: it draws nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local CartView = {}

CartView.name = "CartView"

-- Stores dependencies and creates state. Must not yield.
function CartView.init(_context: ClientContext) end

-- Connects events and starts loops.
function CartView.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.CartViewController = CartView

return controller
