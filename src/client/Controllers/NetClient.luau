--!strict
-- NetClient: sends the player's intents to the server and returns its answers.
-- Skeleton: only the lifecycle so far; R001-T011 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type ClientContext = Context.ClientContext

local NetClient = {}

NetClient.name = "NetClient"

-- Stores dependencies and creates state. Must not yield.
function NetClient.init(_ctx: ClientContext) end

-- Connects events and starts loops.
function NetClient.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: Context.NetClientController = NetClient

return controller
