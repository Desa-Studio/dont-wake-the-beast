--!strict
-- ChatRoom: keeps Roblox's chat window, which is drawn over the interface and takes its touches, off
-- the buttons at the left edge. With a keyboard or a gamepad the chat goes to the bottom left corner,
-- which the HUD leaves free. On touch that corner is of the thumb that moves the player: there the
-- chat stays at the top, closed until the player opens it, and what is at the left edge slides away
-- while it is open. Roblox starts it closed on a phone and open on a tablet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

local PLACE = Theme.Chat
local TIMING = Theme.Motion

-- What slides away: a holder that covers its layer, and what its last move is made of.
type Slide = { holder: Frame, move: Packages.Trove }

local ChatRoom = {}

local slides: { Slide } = {}
local folded = false

-- Takes `slide` out, or brings it back. Each move starts from where the last one left it.
local function play(slide: Slide)
	local holder, away = slide.holder, folded
	slide.move:Clean()
	holder.Visible = true
	local goal = { Position = if away then UDim2.fromScale(-PLACE.Slide, 0) else UDim2.new() }
	local info = if away then TIMING.WindowClose else TIMING.WindowOpen
	local tween: Tween = slide.move:Add(TweenService:Create(holder, info, goal))
	slide.move:Connect(tween.Completed, function(playback: Enum.PlaybackState)
		if away and playback == Enum.PlaybackState.Completed then
			holder.Visible = false
		end
	end)
	tween:Play()
end

-- A frame that covers `parent`, owned by `trove`, for a piece the chat window would cover on touch.
function ChatRoom.holder(parent: Instance, trove: Packages.Trove): Frame
	local holder: Frame = trove:Add(Layers.frame("LeftEdge", nil))
	local slide: Slide = { holder = holder, move = trove:Extend() }
	table.insert(slides, slide)
	trove:Add(function()
		local index = table.find(slides, slide)
		if index then
			table.remove(slides, index)
		end
	end)
	holder.Parent = parent
	return holder
end

-- Puts `piece` in `layer`, the root of the HUD: at the left edge, in a holder that slides away with the
-- rest of it, but on a phone, where the piece goes somewhere else.
function ChatRoom.keepAside(piece: GuiObject, layer: Instance, trove: Packages.Trove)
	local holder = ChatRoom.holder(layer, trove)
	HudLayout.follow(layer, trove, function(compact: boolean)
		piece.Parent = if compact then layer else holder
	end)
end

local function fold(away: boolean)
	if away == folded then
		return
	end
	folded = away
	for _, slide in slides do
		play(slide)
	end
end

-- Whether what is at the left edge is away, with the chat in its place.
function ChatRoom.isFolded(): boolean
	return folded
end

-- Whether the player touches the screen: the chat goes at the top then.
local function isTouched(ctx: ClientContext): boolean
	local preferredInput = ctx.deps.preferredInput
	return preferredInput ~= nil and preferredInput() == Enum.PreferredInput.Touch
end

-- The room of the chat in `layer`, in the px of the layer: at the top, up to the Sleep bars; at the
-- bottom, up to what goes at the bottom center and under the buttons.
local function roomOf(layer: GuiObject, touched: boolean): Vector2
	local size = HudLayout.sizeOf(layer)
	local center = if touched then HudLayout.stackWidth else PLACE.BottomCenter
	local buttons = if HudLayout.isCompact(layer) then PLACE.TilesBottom else PLACE.ButtonsBottom
	return Vector2.new(
		(size.X - center) / 2 - PLACE.Clear,
		if touched then size.Y else size.Y - buttons
	)
end

-- A function that closes the chat if it was Roblox who opened it, and says whether it did. Roblox opens
-- a tablet's chat by itself as the game starts, over the buttons a new player needs first, and may do
-- it again right after the game closes it. Any later, and for a player who did not start `touched`, it
-- is the player who opens it.
local function undoer(
	chat: ClientContext.ChatWindow,
	touched: boolean,
	clock: (() -> number)?
): () -> boolean
	if clock == nil then
		return function()
			return false
		end
	end
	local startedAt = clock()
	local closedAt: number? = nil
	return function()
		local now = clock()
		local isRoblox = touched
			and now - startedAt < PLACE.OpensWithin
			and now - (closedAt or now) < PLACE.Settle
		if isRoblox and chat.setOpen(false) then
			closedAt = closedAt or now
			return true
		end
		return false
	end
end

-- Keeps the chat and the left edge of `layer`, the root of the HUD, apart until `trove` is cleaned.
function ChatRoom.follow(layer: GuiObject, ctx: ClientContext, trove: Packages.Trove)
	local chat = ctx.deps.chat
	if chat == nil then
		return
	end
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	local undo = undoer(chat, isTouched(ctx), clock)
	local function look()
		local touched, open = isTouched(ctx), chat.isOpen()
		if touched and open and not HudLayout.isCompact(layer) and undo() then
			open = false
		end
		fold(touched and open)
	end
	local function place()
		local touched = isTouched(ctx)
		local screen, size = layer.AbsoluteSize, HudLayout.sizeOf(layer)
		if size.X > 0 then
			chat.place(not touched, screen, roomOf(layer, touched) * (screen.X / size.X))
		end
		look()
	end
	trove:Add(function()
		folded = false
	end)
	HudLayout.follow(layer, trove, place)
	local onPreferredInput = ctx.deps.onPreferredInput
	if onPreferredInput then
		local stop = onPreferredInput(place)
		trove:Add(function()
			stop()
		end)
	end
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			debug.profilebegin("ChatRoom")
			if clock() - lastLook >= Theme.Progress.CheckSeconds then
				lastLook = clock()
				look()
			end
			debug.profileend()
		end)
	end
end

return ChatRoom
