--!strict
-- ChatPrefix: what a chat message shows before the name of who wrote it. The only module that
-- sets TextChatService.OnIncomingMessage, which takes one function in the whole client.
local TextChatService = game:GetService("TextChatService")

-- Returns the prefix of a message of the player `userId` whose prefix was `prefix`, or nil to
-- leave it as it is.
export type PrefixOf = (userId: number, prefix: string) -> string?

local ChatPrefix = {}

-- The attribute of a Player with the tag they show in the chat: the server sets it and the engine
-- shows it to every client.
ChatPrefix.TAG_ATTRIBUTE = "ChatTag"

-- Returns what changes in `message` by `prefixOf`, or nil when nothing does. A message of the
-- system has no player and never changes.
function ChatPrefix.propertiesOf(
	message: TextChatMessage,
	prefixOf: PrefixOf
): TextChatMessageProperties?
	local source = message.TextSource
	local prefix: string? = nil
	if source then
		prefix = prefixOf(source.UserId, message.PrefixText)
	end
	if not prefix then
		return nil
	end
	local properties = Instance.new("TextChatMessageProperties")
	properties.PrefixText = prefix
	return properties
end

-- Shows every message from now on with the prefix `prefixOf` gives it. Only on the client.
function ChatPrefix.set(prefixOf: PrefixOf)
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): any
		return ChatPrefix.propertiesOf(message, prefixOf)
	end
end

return ChatPrefix
