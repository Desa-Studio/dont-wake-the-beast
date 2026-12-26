--!strict
-- Motion: how the interface moves, with the timings of Theme.Motion. One loop turns and pulses
-- whatever registers in it and is drawn; a press, a hover and the opening of a window are tweens,
-- one at a time for each piece (Buttons, Windows). It also carries the gamepad focus in and out of
-- the windows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Theme = require(script.Parent.Theme)
local Buttons = require(script.Buttons)
local Windows = require(script.Windows)

local TIMING = Theme.Motion
local PROFILE_LABEL = "UIMotion"

export type ButtonTarget = Buttons.ButtonTarget
export type ButtonMotion = Buttons.ButtonMotion
export type WindowTarget = Windows.WindowTarget
export type Selection = Windows.Selection

-- `apply` writes a value on what pulses; `base` is the value it had when it registered.
-- `instance` is the scale or outline, drawn when its parent is; `isShown`, whether it was drawn
-- at the last check. Of those with a `turn` only the first, the lowest, moves: one thing calls at a time.
type Pulse = {
	instance: Instance,
	apply: (value: number) -> (),
	base: number,
	amount: number,
	turn: number?,
	isShown: boolean,
}

local Motion = {}

local connections = Trove.new()
local started = false
-- Seconds the loop has run: the phase of every pulse.
local clock = 0
local spinning: { GuiObject } = {}
local pulsing: { Pulse } = {}
-- The registrations that were drawn at the last check: the only ones the loop moves.
local shownSpinning: { GuiObject } = {}
local shownPulsing: { Pulse } = {}
-- Seconds since the last check, and whether something registered since then.
local sinceCheck = 0
local isStale = true

-- Takes `item` out of `list` without leaving a hole. Does nothing when it is not there.
local function remove<T>(list: { T }, item: T)
	local index = table.find(list, item)
	if index then
		list[index] = list[#list]
		list[#list] = nil
	end
end

-- Whether `instance` is drawn: a GuiObject itself, a scale or an outline through its parent, in
-- a screen that is enabled.
local function isDrawn(instance: Instance): boolean
	local object = if instance:IsA("GuiObject") then instance else instance.Parent
	if object == nil or not object:IsA("GuiObject") or not Windows.isShown(object) then
		return false
	end
	local screen = object:FindFirstAncestorWhichIsA("LayerCollector")
	return screen ~= nil and screen.Enabled
end

-- Works out again which registrations are drawn.
local function check()
	table.clear(shownSpinning)
	for _, instance in spinning do
		if isDrawn(instance) then
			table.insert(shownSpinning, instance)
		end
	end
	table.clear(shownPulsing)
	local drawnOnes: { [Pulse]: boolean }, first = {}, math.huge
	for _, pulse in pulsing do
		if isDrawn(pulse.instance) then
			drawnOnes[pulse] = true
			first = math.min(first, pulse.turn or math.huge)
		end
	end
	for _, pulse in pulsing do
		local drawn = drawnOnes[pulse] == true and (pulse.turn or first) <= first
		if drawn then
			table.insert(shownPulsing, pulse)
		elseif pulse.isShown then
			-- Hidden mid-wave, or no longer the first: back to its own value, so it never shows a stale one when it is
			-- drawn again before the next check.
			pulse.apply(pulse.base)
		end
		pulse.isShown = drawn
	end
	sinceCheck, isStale = 0, false
end

-- Moves what is drawn. What is hidden is found again every VisibilityCheckSeconds, and at once
-- after something registers; a release leaves the lists without a check.
local function step(dt: number)
	debug.profilebegin(PROFILE_LABEL)
	clock += dt
	sinceCheck += dt
	if isStale or sinceCheck >= TIMING.VisibilityCheckSeconds then
		check()
	end
	local turn = TIMING.SpinSpeed * dt
	for _, instance in shownSpinning do
		instance.Rotation = (instance.Rotation + turn) % 360
	end
	local wave = math.max(0, math.sin(clock * TIMING.Pulse.Speed))
	for _, pulse in shownPulsing do
		pulse.apply(pulse.base * (1 + pulse.amount * wave))
	end
	debug.profileend()
end

local function stop()
	connections:Clean()
	started = false
	clock = 0
	isStale = true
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

-- How many instances are registered in the loop, drawn or not.
function Motion.activeCount(): number
	return #spinning + #pulsing
end

-- Turns `instance` for as long as it is registered and drawn. Returns the function that
-- releases it.
function Motion.spin(instance: GuiObject): () -> ()
	table.insert(spinning, instance)
	isStale = true
	return function()
		remove(spinning, instance)
		remove(shownSpinning, instance)
	end
end

-- Registers a pulse and returns the function that releases it and gives its value back.
local function addPulse(pulse: Pulse): () -> ()
	table.insert(pulsing, pulse)
	isStale = true
	return function()
		if table.find(pulsing, pulse) then
			remove(pulsing, pulse)
			remove(shownPulsing, pulse)
			pulse.apply(pulse.base)
			-- The next in turn may start.
			isStale = isStale or pulse.turn ~= nil
		end
	end
end

-- Makes a scale or the thickness of an outline pulse from the value it has now, while its parent
-- is drawn and, with a `turn` (Motion/Pulse), while no other that is drawn has a lower one. `amount` is
-- how much, for one that is not to pulse as the rest. Returns the function that releases it and gives that value back.
function Motion.pulse(instance: UIScale | UIStroke, turn: number?, amount: number?): () -> ()
	if instance:IsA("UIScale") then
		local function apply(value: number)
			instance.Scale = value
		end
		return addPulse({
			instance = instance,
			apply = apply,
			base = instance.Scale,
			amount = amount or TIMING.Pulse.Scale,
			turn = turn,
			isShown = false,
		})
	end
	local function apply(value: number)
		instance.Thickness = value
	end
	return addPulse({
		instance = instance,
		apply = apply,
		base = instance.Thickness,
		amount = amount or TIMING.Pulse.Stroke,
		turn = turn,
		isShown = false,
	})
end

-- Hover, press and focus of a button: its scale grows under the pointer or the gamepad focus,
-- drops at once on a press and springs back on release.
Motion.bindButton = Buttons.bind
-- Turns a button off or on for the gamepad focus.
Motion.setOff = Buttons.setOff
-- Fires each time a button that takes input is activated: Audio clicks with it.
Motion.Tapped = Buttons.Tapped
-- Replaces where Motion reads and writes the gamepad focus; GuiService until it is called.
Motion.setSelection = Windows.setSelection
-- Moves the gamepad focus: into the window that is open, or onto the first control of a piece.
Motion.hasWindow = Windows.isOpen
Motion.keepFocus = Windows.keepFocus
Motion.focusFirst = Windows.focusFirst
Motion.isShown = Windows.isShown
-- Shows a window with a bounce from below and takes the gamepad focus into it.
Motion.openWindow = Windows.open
-- Hides a window, puts its buttons back to rest and gives back the gamepad focus it held.
Motion.closeWindow = Windows.close

return Motion
