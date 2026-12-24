--!strict
-- HarnessChat: the part of ClientHarness that stands in for Roblox's chat window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChatWindow = require(ReplicatedStorage.Shared.Types.ChatWindow)

-- What it reads and writes of a ClientHarness.Harness, whose fields say what each one is.
type State = {
	chatOpen: boolean,
	chatReady: boolean,
	chatPlace: { atBottom: boolean, screen: Vector2, room: Vector2 }?,
}

local HarnessChat = {}

function HarnessChat.of(harness: State): ChatWindow.ChatWindow
	return {
		isOpen = function(): boolean
			return harness.chatOpen
		end,
		setOpen = function(open: boolean): boolean
			if harness.chatReady then
				harness.chatOpen = open
			end
			return harness.chatReady
		end,
		place = function(atBottom: boolean, screen: Vector2, room: Vector2)
			harness.chatPlace = { atBottom = atBottom, screen = screen, room = room }
		end,
	}
end

return HarnessChat
