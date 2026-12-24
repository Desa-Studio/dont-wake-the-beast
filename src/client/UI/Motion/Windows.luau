--!strict
-- Windows: how a window opens and closes, and the gamepad focus it takes in and gives back. It also knows
-- whether a piece is drawn.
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
	-- Whether the player moves through the interface with the focus, not with a pointer.
	read usesGamepad: () -> boolean,
}

type WindowState = {
	isOpen: boolean,
	-- Where the focus was when the window opened, to give it back when it closes.
	returnTo: GuiObject?,
	-- How many more looks the focus put inside may still move to a better control, and where it is.
	settling: number,
	-- How many looks are left until its lists are readied again: their rows come and go.
	untilTidy: number,
	entered: GuiObject?,
	-- What its last move is made of.
	read moves: Packages.Trove,
}

local Windows = {}

-- A window draws what it holds, and the engine places it, in the frames after it opens.
local SETTLE_LOOKS = 5
local TIDY_LOOKS = 15

local windows: { [WindowTarget]: WindowState } = {}
-- The window that opened last and is still open: the one that has the focus.
local front: WindowTarget? = nil
-- Where the gamepad focus is read and written.
local selection: Selection = {
	get = function(): GuiObject?
		return GuiService.SelectedObject
	end,
	set = function(object: GuiObject?)
		GuiService.SelectedObject = object
	end,
	usesGamepad = function(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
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

-- The state of a window, made the first time it opens or closes and kept until its trove goes.
local function stateOf(target: WindowTarget): WindowState
	local existing = windows[target]
	if existing then
		return existing
	end
	local trove = target.trove
	local state: WindowState = {
		isOpen = false,
		settling = 0,
		untilTidy = 0,
		moves = trove:Extend(),
	}
	trove:Add(function()
		windows[target] = nil
		if front == target then
			front = nil
		end
	end)
	windows[target] = state
	return state
end

-- Takes the window from where it is to the size of `scale` and to as many px under its place as `slide` says,
-- and returns the tween of its size. Each move has tweens of its own: of two that are kept, both played in one
-- frame while either still moves, the wrong one wins, and canceling them first stops both. Two presses in one
-- frame left the window shrunk or on the screen for good.
local function move(
	target: WindowTarget,
	state: WindowState,
	scale: { by: TweenInfo, to: number },
	slide: { by: TweenInfo, to: number }
): Tween
	local moves = state.moves
	moves:Clean()
	local grow: Tween = moves:Add(TweenService:Create(target.scale, scale.by, { Scale = scale.to }))
	local shift: Tween = moves:Add(TweenService:Create(target.content, slide.by, slideTo(slide.to)))
	grow:Play()
	shift:Play()
	return grow
end

-- Replaces where Motion reads and writes the gamepad focus; GuiService until it is called.
function Windows.setSelection(access: Selection)
	selection = access
end

-- Readies the lists inside `parent` for the focus: it goes through their buttons, also the ones that are
-- off, and stops at the list itself only when it has none.
local function tidyLists(parent: GuiObject)
	for _, list in parent:GetDescendants() do
		if list:IsA("ScrollingFrame") then
			local hasButton = false
			for _, button in list:GetDescendants() do
				if button:IsA("GuiButton") then
					hasButton = hasButton or Windows.isShown(button)
					button.Selectable = button.Selectable or Buttons.isOff(button)
				end
			end
			list.Selectable = not hasButton
		end
	end
end

-- Whether `object` is the X that closes a window.
local function isClose(object: Instance): boolean
	return object:IsA("GuiButton") and object.SelectionOrder >= Theme.Sizes.WindowClose.Order
end

-- How good `object` is to receive the focus, the lowest first: a control, one that is off, a list to
-- scroll, and last the X of the window. Nil when it can not take the focus at all.
local function rankOf(object: Instance): number?
	if isClose(object) then
		return 4
	end
	if not (object:IsA("GuiObject") and object.Selectable) then
		return nil
	end
	if object:IsA("GuiButton") then
		return if Buttons.isOff(object) then 2 else 1
	end
	return if object:IsA("ScrollingFrame") then 3 else nil
end

-- Whether `a` goes before `b` as they are read: by their order, from the top and from the left.
local function isBefore(a: GuiObject, b: GuiObject): boolean
	if a.SelectionOrder ~= b.SelectionOrder then
		return a.SelectionOrder < b.SelectionOrder
	end
	local from, to = a.AbsolutePosition, b.AbsolutePosition
	if math.abs(from.Y - to.Y) >= 1 then
		return from.Y < to.Y
	end
	return from.X < to.X
end

-- The first control inside `parent` that works and shows; its X only when there is nothing else.
local function firstControl(parent: GuiObject): GuiObject?
	local best: GuiObject?, bestRank = nil, math.huge
	for _, object in parent:GetDescendants() do
		local rank = rankOf(object)
		if rank and rank <= bestRank then
			-- Reason: only a GuiObject has a rank.
			local control = object :: GuiObject
			local isBetter = best == nil or rank < bestRank or isBefore(control, best)
			if isBetter and Windows.isShown(control) then
				best, bestRank = control, rank
			end
		end
	end
	return best
end

-- Moves the focus onto the first control of `parent`, if it has any.
function Windows.focusFirst(parent: GuiObject)
	local control = firstControl(parent)
	if control then
		selection.set(control)
	end
end

-- Readies `parent` for the focus and returns its first control. The X is no stop on the way while there
-- is another one: a push to the side of the last beast landed on it, and the next press closed the panel
-- instead of selling. Back closes from anywhere.
local function tidy(parent: GuiObject): GuiObject?
	tidyLists(parent)
	local first = firstControl(parent)
	for _, object in parent:GetDescendants() do
		if isClose(object) then
			-- Reason: only a GuiButton is an X.
			(object :: GuiButton).Selectable = object == first
		end
	end
	return first
end

local function enter(target: WindowTarget, state: WindowState)
	state.entered = tidy(target.instance)
	selection.set(state.entered)
end

-- Whether a window is open.
function Windows.isOpen(): boolean
	return front ~= nil
end

-- Keeps the focus inside the window that is open: it comes back when what had it is gone, went off or
-- is outside, and just after opening it moves on to a better control that was not there yet.
function Windows.keepFocus()
	local target = front
	if target == nil then
		return
	end
	local state = windows[target]
	local current = selection.get()
	state.untilTidy -= 1
	if state.untilTidy <= 0 then
		state.untilTidy = TIDY_LOOKS
		tidy(target.instance)
	end
	local isInside = current ~= nil
		and current.Selectable
		and current:IsDescendantOf(target.instance)
		and Windows.isShown(current)
	if state.settling > 0 then
		state.settling -= 1
		isInside = isInside and current ~= state.entered
	end
	if not isInside then
		enter(target, state)
	end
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
	move(target, state, { by = TIMING.WindowOpen, to = 1 }, { by = TIMING.WindowSlide, to = 0 })
	front = target
	state.settling = SETTLE_LOOKS
	local current = selection.get()
	if current or selection.usesGamepad() then
		local isOutside = current and not current:IsDescendantOf(target.instance)
		state.returnTo = if isOutside then current else nil
		enter(target, state)
	end
end

-- Gives the focus a window held back to where it was before the window opened, or lets go of it when that
-- piece is gone or hidden, or when the player has moved on to a mouse or a finger.
local function giveFocusBack(target: WindowTarget, state: WindowState)
	local current = selection.get()
	local returnTo = state.returnTo
	state.returnTo = nil
	-- A window opened from this one goes back to where this one came from: its button hides with it.
	for _, other in windows do
		if other.returnTo and other.returnTo:IsDescendantOf(target.instance) then
			other.returnTo = returnTo
		end
	end
	if current and not current:IsDescendantOf(target.instance) then
		return
	end
	local goesBack = returnTo ~= nil and selection.usesGamepad() and Windows.isShown(returnTo)
	selection.set(if goesBack then returnTo else nil)
end

-- Hides a window once it has shrunk away, puts its buttons back to rest and gives back the
-- gamepad focus it held.
function Windows.close(target: WindowTarget)
	local state = stateOf(target)
	if not state.isOpen then
		return
	end
	state.isOpen = false
	if front == target then
		front = nil
	end
	local shrink = move(
		target,
		state,
		{ by = TIMING.WindowClose, to = TIMING.Window.CloseScale },
		{ by = TIMING.WindowClose, to = TIMING.Window.CloseOffset }
	)
	state.moves:Connect(shrink.Completed, function(playback: Enum.PlaybackState)
		-- A window opened again while it was closing stays visible.
		if playback == Enum.PlaybackState.Completed and not state.isOpen then
			target.instance.Visible = false
		end
	end)
	Buttons.resetInside(target.instance)
	giveFocusBack(target, state)
end

return Windows
