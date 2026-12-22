--!strict
-- ChatTags: puts the tag of each player, which the server gives, before their name in the chat. A
-- skeleton until R001-T078, and it stays one if the cut `vip` leaves the pass out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local ChatTags = {}

ChatTags.name = "ChatTags"

-- Stores dependencies. Must not yield.
function ChatTags.init(_context: ClientContext.ClientContext) end

function ChatTags.start() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ChatTagsController = ChatTags

return controller
