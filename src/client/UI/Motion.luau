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

-- What the engine events of a button call; a piece exposes them so that a screen can drive it.
export type ButtonMotion = {
	-- The pointer or the gamepad focus is on the button, or left it.
	read hover: (over: boolean) -> (),
	read press: () -> (),
	read release: () -> (),
	-- An activation that came without a press, as from a gamepad: the same bounce.
	read tap: () -> (),
	-- Back to rest at once, for a button that stops taking input.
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

type WindowState = {
	isOpen: boolean,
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

-- Starts the one loop, on a signal that fires every frame with the seconds since the last one.
-- Starting again does nothing.
function Motion.start(frame: Context.FrameSignal)
	if started then
		return
	end
	started = true
	connections:Connect(frame, step)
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

-- Connects the engine events of a button to its motion. Only a mouse hovers: a touch that
-- counted as a hover would leave the button grown after the finger is gone.
local function wireButton(target: ButtonTarget, motion: ButtonMotion)
	local button, trove = target.instance, target.trove
	local function leave()
		motion.hover(false)
		-- A pointer or a focus that leaves the button lets go of it.
		motion.release()
	end
	trove:Connect(button.InputBegan, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			motion.hover(true)
		end
	end)
	trove:Connect(button.InputEnded, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			leave()
		elseif input.UserInputType == Enum.UserInputType.Touch then
			-- A finger that slides off the button never gets to MouseButton1Up.
			motion.release()
		end
	end)
	trove:Connect(button.SelectionGained, function()
		motion.hover(true)
	end)
	trove:Connect(button.SelectionLost, leave)
	trove:Connect(button.MouseButton1Down, motion.press)
	trove:Connect(button.MouseButton1Up, motion.release)
end

-- Hover, press and focus of a button: its scale grows under the pointer or the gamepad focus,
-- drops at once on a press and springs back on release.
function Motion.bindButton(target: ButtonTarget): ButtonMotion
	local button, trove = target.instance, target.trove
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
			isOver = over and button.Active
			if not isHeld then
				local settle = if isOver then toHover else toRest
				settle:Play()
			end
		end,
		press = function()
			if button.Active then
				isHeld = true
				toPressed:Play()
			end
		end,
		release = function()
			if isHeld then
				isHeld = false
				local spring = if isOver then backToHover else backToRest
				spring:Play()
			end
		end,
		tap = function()
			if not isHeld then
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
	wireButton(target, motion)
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

-- Whether the player is moving through the interface with a gamepad.
local function usesGamepad(): boolean
	return GuiService.SelectedObject ~= nil
		or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- Shows a window with a bounce from below and takes the gamepad focus into it.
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
		GuiService:Select(target.instance)
	end
end

-- Hides a window once it has shrunk away, and lets go of the gamepad focus it held.
function Motion.closeWindow(target: WindowTarget)
	local state = stateOf(target)
	if not state.isOpen then
		return
	end
	state.isOpen = false
	state.closeScale:Play()
	state.closeSlide:Play()
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(target.instance) then
		GuiService.SelectedObject = nil
	end
end

return Motion
