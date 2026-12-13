--!strict
-- Windows: how a window opens and closes, with tweens made once per window and played again, and
-- the gamepad focus it takes in and gives back. It also knows whether a piece is drawn.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local Buttons = require(script.Parent.Buttons)

local TIMING = Theme.Motion

export type WindowTarget = {
	-- What shows and hides, and what slides and scales inside it.
	read instance: GuiObject,
	read content: GuiObject,
	read scale: UIScale,
	read trove: Packages.Trove,
}

-- How Motion reaches the gamepad focus: GuiService in the game. The engine only lets it move
-- inside a PlayerGui, so a test passes a stand-in through `Motion.setSelection`.
export type Selection = {
	read get: () -> GuiObject?,
	read set: (object: GuiObject?) -> (),
	-- Moves the focus onto the first selectable piece inside `parent`.
	read enter: (parent: GuiObject) -> (),
}

type WindowState = {
	isOpen: boolean,
	-- Where the focus was when the window opened, to give it back when it closes.
	returnTo: GuiObject?,
	openScale: Tween,
	openSlide: Tween,
	closeScale: Tween,
	closeSlide: Tween,
}

local Windows = {}

local windows: { [WindowTarget]: WindowState } = {}
-- Where the gamepad focus is read and written.
local selection: Selection = {
	get = function(): GuiObject?
		return GuiService.SelectedObject
	end,
	set = function(object: GuiObject?)
		GuiService.SelectedObject = object
	end,
	enter = function(parent: GuiObject)
		GuiService:Select(parent)
	end,
}

-- Whether `object` is still in a screen and drawn: neither it nor any frame above it is hidden.
function Windows.isShown(object: GuiObject): boolean
	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return current ~= nil and current:IsA("LayerCollector")
end

local function slideTo(offset: number): { [string]: UDim2 }
	return { Position = UDim2.new(0.5, 0, 0.5, offset) }
end

-- The tweens of a window, made the first time it opens or closes and kept in its trove.
local function stateOf(target: WindowTarget): WindowState
	local existing = windows[target]
	if existing then
		return existing
	end
	local scale, content, trove = target.scale, target.content, target.trove
	local state: WindowState = {
		isOpen = false,
		openScale = trove:Add(TweenService:Create(scale, TIMING.WindowOpen, { Scale = 1 })),
		openSlide = trove:Add(TweenService:Create(content, TIMING.WindowSlide, slideTo(0))),
		closeScale = trove:Add(
			TweenService:Create(scale, TIMING.WindowClose, { Scale = TIMING.Window.CloseScale })
		),
		closeSlide = trove:Add(
			TweenService:Create(content, TIMING.WindowClose, slideTo(TIMING.Window.CloseOffset))
		),
	}
	trove:Connect(state.closeScale.Completed, function(playback: Enum.PlaybackState)
		-- A window opened again while it was closing stays visible.
		if playback == Enum.PlaybackState.Completed and not state.isOpen then
			target.instance.Visible = false
		end
	end)
	trove:Add(function()
		windows[target] = nil
	end)
	windows[target] = state
	return state
end

-- Replaces where Motion reads and writes the gamepad focus; GuiService until it is called.
function Windows.setSelection(access: Selection)
	selection = access
end

-- Whether the player is moving through the interface with a gamepad.
local function usesGamepad(): boolean
	return selection.get() ~= nil or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- Shows a window with a bounce from below and takes the gamepad focus into it, remembering
-- where the focus was.
function Windows.open(target: WindowTarget)
	local state = stateOf(target)
	if state.isOpen then
		return
	end
	state.isOpen = true
	target.scale.Scale = TIMING.Window.OpenScale
	target.content.Position = UDim2.new(0.5, 0, 0.5, TIMING.Window.OpenOffset)
	target.instance.Visible = true
	state.openScale:Play()
	state.openSlide:Play()
	if usesGamepad() then
		local current = selection.get()
		local isOutside = current and not current:IsDescendantOf(target.instance)
		state.returnTo = if isOutside then current else nil
		selection.enter(target.instance)
	end
end

-- Gives the focus a window held back to where it was before the window opened, or lets go of
-- it when that piece is gone or hidden.
local function giveFocusBack(target: WindowTarget, state: WindowState)
	local current = selection.get()
	local returnTo = state.returnTo
	state.returnTo = nil
	if current and not current:IsDescendantOf(target.instance) then
		return
	end
	selection.set(if returnTo and Windows.isShown(returnTo) then returnTo else nil)
end

-- Hides a window once it has shrunk away, puts its buttons back to rest and gives back the
-- gamepad focus it held.
function Windows.close(target: WindowTarget)
	local state = stateOf(target)
	if not state.isOpen then
		return
	end
	state.isOpen = false
	state.closeScale:Play()
	state.closeSlide:Play()
	Buttons.resetInside(target.instance)
	giveFocusBack(target, state)
end

return Windows
