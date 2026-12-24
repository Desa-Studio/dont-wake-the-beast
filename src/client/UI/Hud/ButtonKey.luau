--!strict
-- ButtonKey: a key of the interface that presses a button of the HUD, and says so on it (spec 007, J2). It
-- does nothing behind a panel, nor while the button does not show. A gamepad, which has no button left for
-- it, reads the way through the menu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)

local ButtonKey = {}

-- Has `action` press `button` until `trove` is cleaned. Returns the badge that says so, born on the top left
-- corner of the button.
function ButtonKey.bind(
	button: Button.Handle,
	action: ClientContext.InterfaceAction,
	ctx: ClientContext.ClientContext,
	trove: Packages.Trove
): Frame
	local hint = KeyHint.new(button.instance, ctx, action, "Menu")
	Layers.own(trove, hint)
	trove:Connect(ctx.Input.InterfaceBegan, function(began: ClientContext.InterfaceAction)
		local isFree = ctx.PanelControls.current() == nil
		if began == action and isFree and Motion.isShown(button.instance) then
			button.activate()
		end
	end)
	return hint.instance
end

return ButtonKey
