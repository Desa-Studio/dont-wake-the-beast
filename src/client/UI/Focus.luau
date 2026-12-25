--!strict
-- Focus: where the focus is for a player without a finger or a mouse (decision D103). It goes into the
-- panel that opens, whoever opened it, and stays inside; Menu takes it to the buttons of the HUD, or opens the
-- menu for who carries a beast, which takes them away (Hud/HandsFull), and Back lets go of it there, which
-- gives the player the jump back. So does the stick that walks: while something has the focus the engine keeps
-- the stick to itself and the character stands still, and it gives it back once the stick has gone through its
-- center. A pointer takes the focus away, and the next press of the gamepad brings it back to the panel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local HandsFull = require(script.Parent.Hud.HandsFull)
local Motion = require(script.Parent.Motion)
local Layers = require(script.Parent.Primitives.Layers)
local Theme = require(script.Parent.Theme)

type ClientContext = ClientContext.ClientContext

-- The piece of the HUD that Menu enters.
local MENU = "PanelButtons"

local Focus = {}

-- Draws the focus of what has no ring of its own, such as a list, as the one of the buttons.
local function paintDefault(guiRoot: Instance, trove: Packages.Trove)
	if guiRoot:IsA("PlayerGui") then
		guiRoot.SelectionImageObject = trove:Add(Layers.ring(Theme.Sizes.Outline))
	end
end

-- Where the focus is read and written, and whether the player moves through the interface with it.
type State = {
	read moveTo: (object: GuiObject?) -> (),
	read selected: () -> GuiObject?,
	navigating: boolean,
}

local function letGo(state: State)
	state.navigating = false
	if state.selected() then
		state.moveTo(nil)
	end
end

-- Answers a key of the interface: Back and Menu, while no window is open, move the focus of the HUD.
local function onKey(
	state: State,
	ctx: ClientContext,
	hud: Instance,
	action: ClientContext.InterfaceAction
)
	-- A number leaves the hand on the keyboard: the arrows go on from there.
	state.navigating = true
	if Motion.hasWindow() then
		return
	elseif action == "Back" or state.selected() then
		-- Menu leaves the way it entered, on a keyboard: while something has the focus the engine keeps
		-- DPadUp to itself, to go up, and it never gets here.
		state.moveTo(nil)
	elseif action == "Menu" and HandsFull.now(ctx) then
		-- Not over the offer to save the beast, which lasts seconds.
		if ctx.ShopControls.escape() == nil then
			ctx.PanelControls.open("More")
		end
	elseif action == "Menu" then
		local menu = hud:FindFirstChild(MENU, true)
		if menu and menu:IsA("GuiObject") then
			Motion.focusFirst(menu)
		end
	end
end

-- Keeps the focus in the open window or, without one, out of what no longer shows. Wherever it is, it is
-- something to go back from.
local function look(state: State, input: ClientContext.InputController)
	local isOpen = Motion.hasWindow()
	if isOpen and state.navigating then
		Motion.keepFocus()
	end
	local current = state.selected()
	if current and not isOpen and not Motion.isShown(current) then
		state.moveTo(nil)
		current = nil
	end
	input.setBack("Focus", current ~= nil)
end

-- Follows the device and the panels for as long as `trove` lives. `hud` is the root of the HUD and
-- `guiRoot`, where the interface is mounted. Without the focus in `deps` it does nothing.
function Focus.follow(ctx: ClientContext, hud: Instance, guiRoot: Instance, trove: Packages.Trove)
	local deps, input = ctx.deps, ctx.Input
	local moveTo, selected = deps.select, deps.selected
	if not (moveTo and selected) then
		return
	end
	local state: State =
		{ moveTo = moveTo, selected = selected, navigating = input.device() == "Gamepad" }
	Motion.setSelection({
		get = selected,
		set = moveTo,
		usesGamepad = function(): boolean
			return state.navigating
		end,
	})
	paintDefault(guiRoot, trove)
	trove:Connect(input.DeviceChanged, function(device: ClientContext.Device)
		letGo(state)
		state.navigating = device == "Gamepad"
	end)
	trove:Connect(input.InterfaceBegan, function(action: ClientContext.InterfaceAction)
		onKey(state, ctx, hud, action)
	end)
	if deps.onInputUsed then
		local stop = deps.onInputUsed(function(kind: ClientContext.InputKind)
			if kind == "Pointer" then
				letGo(state)
				return
			end
			state.navigating = true
			if kind == "Stick" and not Motion.hasWindow() and selected() then
				moveTo(nil)
			end
		end)
		trove:Add(function()
			stop()
		end)
	end
	if deps.frame then
		trove:Connect(deps.frame, function()
			debug.profilebegin("Focus")
			look(state, input)
			debug.profileend()
		end)
	end
end

return Focus
