--!strict
-- Buttons: the hover, press and focus motion of a button. It keeps the motion of every live button so a
-- window that closes can put the buttons inside it back to rest.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local OneMove = require(script.Parent.OneMove)

local TIMING = Theme.Motion

-- What a piece hands over to be animated. Everything Motion makes for it goes into its trove,
-- so the piece takes it down with itself.
export type ButtonTarget = {
	read instance: GuiButton,
	read scale: UIScale,
	read trove: Packages.Trove,
	-- Whether its activation makes no click: a button that is held down, whose release is no press.
	read silent: boolean?,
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

local tapped: Packages.Signal<> = Signal.new()

local Buttons = {}

-- Fires each time a button that takes input, and is not silent, is activated, whatever the device.
Buttons.Tapped = tapped

local buttons: { [GuiButton]: ButtonMotion } = {}
-- The ones that are turned off now.
local off: { [GuiButton]: boolean } = {}

-- Keeps the motion of a button while its piece lives.
local function register(target: ButtonTarget, motion: ButtonMotion)
	local instance = target.instance
	buttons[instance] = motion
	target.trove:Add(function()
		buttons[instance] = nil
		off[instance] = nil
	end)
end

-- Whether an activation came from a pointer, whose press and release already moved the button.
local function isPointer(inputType: Enum.UserInputType?): boolean
	return inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch
end

-- Hover, press and focus of a button: its scale grows under the pointer or the gamepad focus,
-- drops at once on a press and springs back on release.
function Buttons.bind(target: ButtonTarget): ButtonMotion
	local move = OneMove.new(target.scale, target.trove)
	local isOver, isHeld = false, false
	-- To its size with nothing pressed: larger under the pointer.
	local function settle(info: TweenInfo)
		move(info, { Scale = if isOver then TIMING.HoverScale else 1 })
	end

	local motion: ButtonMotion = table.freeze({
		hover = function(over: boolean)
			isOver = over
			if not isHeld then
				settle(TIMING.Hover)
			end
		end,
		press = function()
			isHeld = true
			move(TIMING.Press, { Scale = TIMING.PressScale })
		end,
		release = function()
			if isHeld then
				isHeld = false
				settle(TIMING.Release)
			end
		end,
		tap = function(inputType: Enum.UserInputType?)
			if not target.silent then
				tapped:Fire()
			end
			if not isHeld and not isPointer(inputType) then
				target.scale.Scale = TIMING.PressScale
				settle(TIMING.Release)
			end
		end,
		reset = function()
			isOver, isHeld = false, false
			settle(TIMING.Hover)
		end,
	})
	register(target, motion)
	return motion
end

-- Turns a button off, or on. One that is off takes no focus, except in a list: the focus goes from a
-- row to the next, and could not reach the ones after it; or when it `holdsFocus`, which one that only
-- waits for the server does.
function Buttons.setOff(button: GuiButton, isOff: boolean, holdsFocus: boolean?)
	off[button] = if isOff then true else nil
	button.Selectable = not isOff
		or holdsFocus == true
		or button:FindFirstAncestorWhichIsA("ScrollingFrame") ~= nil
end

function Buttons.isOff(button: GuiButton): boolean
	return off[button] == true
end

-- Puts every live button inside `parent` back to rest.
function Buttons.resetInside(parent: Instance)
	for button, motion in buttons do
		if button:IsDescendantOf(parent) then
			motion.reset()
		end
	end
end

return Buttons
