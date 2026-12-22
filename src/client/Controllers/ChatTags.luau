--!strict
-- ChatTags: puts the tag of each player, which the server gives, before their name in the chat,
-- in the color of the VIP pass, the only tag there is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Shop)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local ChatTags = {}

ChatTags.name = "ChatTags"

local deps: ClientContext.ClientDeps

-- The prefix of a message of the player `userId`, or nil to leave it as it is.
local function prefixOf(userId: number, prefix: string): string?
	local chatTagOf = deps.chatTagOf
	local tag = if chatTagOf then chatTagOf(userId) else nil
	return if tag then `<font color="{Config.VipTagColor}">[{tag}]</font> {prefix}` else nil
end

-- Stores dependencies. Must not yield.
function ChatTags.init(context: ClientContext.ClientContext)
	deps = context.deps
end

function ChatTags.start()
	local setChatPrefix = deps.setChatPrefix
	if setChatPrefix then
		setChatPrefix(prefixOf)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ChatTagsController = ChatTags

return controller
