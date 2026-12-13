--!strict
-- Audio: the sounds of the trip on this client, such as a restless beast or a bump. A skeleton
-- until R001-T032 fills it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

type ClientContext = ClientContext.ClientContext

local Audio = {}

Audio.name = "Audio"

-- Stores dependencies and creates state. Must not yield. Nothing to store yet.
function Audio.init(_ctx: ClientContext) end

-- Connects events. Nothing to follow yet.
function Audio.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.AudioController = Audio

return controller
