--!strict
-- Motion: how the interface moves, with the timings of Theme.Motion. One loop turns and pulses
-- whatever registers in it; a press, a hover and the opening of a window are tweens made once
-- per piece and played again. It also carries the gamepad focus in and out of the windows.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Theme)

local TIMING = Theme.Motion
local PROFILE_LABEL = "UIMotion"

-- What a piece hands over to be animated. Everything Motion makes for it goes into its trove,
-- so the piece takes it down with itself.
export type ButtonTarget = {
	read instance: GuiButton,
	read scale: UIScale,
	read trove: Packages.Trove,
}

-- How a button moves; the piece calls it from the handlers Layers.wire connects.
export type ButtonMotion = {
	-- The pointer or the gamepad focus is on the button, or left it.
	read hover: (over: boolean) -> (),
	read press: () -> (),
	read release: () -> (),
	-- The bounce of an activation that came without a press, as from a gamepad. A click or a
	-- tap already pressed and released the button, so `inputType` of a pointer does nothing.
	read tap: (inputType: Enum.UserInputType?) -> (),
	-- Back to rest at once, for a button that stops taking input or leaves the screen.
	read reset: () -> (),
}

export type WindowTarget = {
	-- What shows and hides, and what slides and scales inside it.
	read instance: GuiObject,
	read content: GuiObject,
	read scale: UIScale,
	read trove: Packages.Trove,
}

-- `apply` writes a value on what pulses; `base` is the value it had when it registered.
type Pulse = { apply: (value: number) -> (), base: number, amount: number }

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

local Motion = {}

local connections = Trove.new()
local started = false
-- Seconds the loop has run: the phase of every pulse.
local clock = 0
local spinning: { GuiObject } = {}
local pulsing: { Pulse } = {}
local windows: { [WindowTarget]: WindowState } = {}
local buttons: { [GuiButton]: ButtonMotion } = {}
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

local function step(dt: number)
	debug.profilebegin(PROFILE_LABEL)
	clock += dt
	local turn = TIMING.SpinSpeed * dt
	for _, instance in spinning do
		instance.Rotation = (instance.Rotation + turn) % 360
	end
	local wave = math.max(0, math.sin(clock * TIMING.Pulse.Speed))
	for _, pulse in pulsing do
		pulse.apply(pulse.base * (1 + pulse.amount * wave))
	end
	debug.profileend()
end

-- Takes `item` out of `list` without leaving a hole. Does nothing when it is not there.
local function remove<T>(list: { T }, item: T)
	local index = table.find(list, item)
	if index then
		list[index] = list[#list]
		list[#list] = nil
	end
end

local function stop()
	connections:Clean()
	started = false
	clock = 0
end

local function alreadyStarted() end

-- Starts the one loop, on a signal that fires every frame with the seconds since the last one,
-- and returns the function that stops it. Starting again while it runs does nothing and returns
-- a function that does nothing. What registered stays registered: each piece owns and releases
-- its own registrations, so a loop started again moves them again.
function Motion.start(frame: Context.FrameSignal): () -> ()
	if started then
		return alreadyStarted
	end
	started = true
	connections:Connect(frame, step)
	return stop
end

-- How many instances the loop is moving.
function Motion.activeCount(): number
	return #spinning + #pulsing
end

-- Turns `instance` for as long as it is registered. Returns the function that releases it.
function Motion.spin(instance: GuiObject): () -> ()
	table.insert(spinning, instance)
	return function()
		remove(spinning, instance)
	end
end

-- Registers a pulse and returns the function that releases it and gives its value back.
local function addPulse(pulse: Pulse): () -> ()
	table.insert(pulsing, pulse)
	return function()
		if table.find(pulsing, pulse) then
			remove(pulsing, pulse)
			pulse.apply(pulse.base)
		end
	end
end

-- Makes a scale or the thickness of an outline pulse from the value it has now. Returns the
-- function that releases it and gives that value back.
function Motion.pulse(instance: UIScale | UIStroke): () -> ()
	if instance:IsA("UIScale") then
		local function apply(value: number)
			instance.Scale = value
		end
		return addPulse({ apply = apply, base = instance.Scale, amount = TIMING.Pulse.Scale })
	end
	local function apply(value: number)
		instance.Thickness = value
	end
	return addPulse({ apply = apply, base = instance.Thickness, amount = TIMING.Pulse.Stroke })
end

-- Keeps the motion of a button while its piece lives, so a window that closes can put the
-- buttons inside it back to rest.
local function register(target: ButtonTarget, motion: ButtonMotion)
	local instance = target.instance
	buttons[instance] = motion
	target.trove:Add(function()
		buttons[instance] = nil
	end)
end

-- Whether an activation came from a pointer, whose press and release already moved the button.
local function isPointer(inputType: Enum.UserInputType?): boolean
	return inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch
end

-- Hover, press and focus of a button: its scale grows under the pointer or the gamepad focus,
-- drops at once on a press and springs back on release.
function Motion.bindButton(target: ButtonTarget): ButtonMotion
	local trove = target.trove
	local function tween(info: TweenInfo, scale: number): Tween
		return trove:Add(TweenService:Create(target.scale, info, { Scale = scale }))
	end
	local toRest, toHover = tween(TIMING.Hover, 1), tween(TIMING.Hover, TIMING.HoverScale)
	local toPressed = tween(TIMING.Press, TIMING.PressScale)
	local backToRest = tween(TIMING.Release, 1)
	local backToHover = tween(TIMING.Release, TIMING.HoverScale)
	local isOver, isHeld = false, false

	local motion: ButtonMotion = table.freeze({
		hover = function(over: boolean)
			isOver = over
			if not isHeld then
				local settle = if isOver then toHover else toRest
				settle:Play()
			end
		end,
		press = function()
			isHeld = true
			toPressed:Play()
		end,
		release = function()
			if isHeld then
				isHeld = false
				local spring = if isOver then backToHover else backToRest
				spring:Play()
			end
		end,
		tap = function(inputType: Enum.UserInputType?)
			if not isHeld and not isPointer(inputType) then
				target.scale.Scale = TIMING.PressScale
				local spring = if isOver then backToHover else backToRest
				spring:Play()
			end
		end,
		reset = function()
			isOver, isHeld = false, false
			toRest:Play()
		end,
	})
	register(target, motion)
	return motion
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
function Motion.setSelection(access: Selection)
	selection = access
end

-- Whether the player is moving through the interface with a gamepad.
local function usesGamepad(): boolean
	return selection.get() ~= nil or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- Whether `object` is still in a screen and drawn, so the focus can land on it.
local function isShown(object: GuiObject): boolean
	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return current ~= nil and current:IsA("LayerCollector")
end

-- Shows a window with a bounce from below and takes the gamepad focus into it, remembering
-- where the focus was.
function Motion.openWindow(target: WindowTarget)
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
	selection.set(if returnTo and isShown(returnTo) then returnTo else nil)
end

-- Hides a window once it has shrunk away, puts its buttons back to rest and gives back the
-- gamepad focus it held.
function Motion.closeWindow(target: WindowTarget)
	local state = stateOf(target)
	if not state.isOpen then
		return
	end
	state.isOpen = false
	state.closeScale:Play()
	state.closeSlide:Play()
	for button, motion in buttons do
		if button:IsDescendantOf(target.instance) then
			motion.reset()
		end
	end
	giveFocusBack(target, state)
end

return Motion
