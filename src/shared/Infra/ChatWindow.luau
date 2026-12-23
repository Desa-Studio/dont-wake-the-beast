--!strict
-- ChatWindow: Roblox's chat window, which is drawn over the interface of the game and takes the
-- touches of what is under it. It says whether it shows, closes it and puts it in a corner. The only
-- module that touches TextChatService.ChatWindowConfiguration; it runs on the client.
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local CORE = "ChatActive"
-- How Roblox sizes the window, measured in Studio on 2026-12-22 on screens from 667 x 375 to
-- 1920 x 1080: a share of the safe area, up to a width. The bar to write and the edges, together
-- `Extra` px tall, never shrink, and the whole is `Margin` px off the edge of the screen.
local NATURAL = table.freeze({ Width = 0.4, MaxWidth = 475, Height = 0.25, Extra = 72, Margin = 8 })
-- What its scales may be, by the documentation of ChatWindowConfiguration.
local MIN_SCALE, MAX_SCALE = 0.5, 1

local ChatWindow = {}

-- The scales of width and of height that fit the window in `room`, both in real px, on a safe area of
-- `screen`. It is never larger than Roblox makes it, nor smaller than Roblox allows.
function ChatWindow.scalesFor(screen: Vector2, room: Vector2): (number, number)
	if screen.X <= 0 or screen.Y <= 0 then
		return MAX_SCALE, MAX_SCALE
	end
	local width = math.min(NATURAL.Width * screen.X, NATURAL.MaxWidth)
	local height = NATURAL.Height * screen.Y
	return math.clamp((room.X - NATURAL.Margin) / width, MIN_SCALE, MAX_SCALE),
		math.clamp((room.Y - NATURAL.Extra) / height, MIN_SCALE, MAX_SCALE)
end

-- Whether the window is on screen. Roblox may say that the chat is active for a player who has no
-- chat: a window that never got a size is not there.
function ChatWindow.isOpen(): boolean
	local known, active = pcall(StarterGui.GetCore, StarterGui, CORE)
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	return known and active == true and window ~= nil and window.AbsoluteSize.X > 0
end

-- Opens or closes the window, as its button in the top bar does. Returns whether Roblox took it: it
-- throws until its own scripts are ready.
function ChatWindow.setOpen(open: boolean): boolean
	local taken = pcall(StarterGui.SetCore, StarterGui, CORE, open)
	return taken
end

-- Puts the window in the bottom left corner or in the top left one, inside `room` real px of a safe
-- area of `screen`.
function ChatWindow.place(atBottom: boolean, screen: Vector2, room: Vector2)
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if window == nil then
		return
	end
	window.HorizontalAlignment = Enum.HorizontalAlignment.Left
	window.VerticalAlignment = if atBottom
		then Enum.VerticalAlignment.Bottom
		else Enum.VerticalAlignment.Top
	window.WidthScale, window.HeightScale = ChatWindow.scalesFor(screen, room)
end

return ChatWindow
