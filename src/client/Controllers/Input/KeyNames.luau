--!strict
-- KeyNames: the part of Input that knows which device the player uses and what names each action on it:
-- the picture Roblox has of a gamepad button, or the text of a key.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Input)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local InputTypes = require(ReplicatedStorage.Shared.Types.Input)

type Device = InputTypes.Device

local KeyNames = {}

local bindings: { [string]: Config.InterfaceBinding } = {}
for _, entry in Config.Actions do
	bindings[entry.Name] = entry.Binding
end
for _, entry in Config.Interface do
	bindings[entry.Name] = entry.Binding
end

-- The device of the player as `deps` tells it; a keyboard when it does not.
function KeyNames.deviceOf(deps: ClientContext.ClientDeps): Device
	local preferred = if deps.preferredInput then deps.preferredInput() else nil
	if preferred == Enum.PreferredInput.Touch then
		return "Touch"
	end
	return if preferred == Enum.PreferredInput.Gamepad then "Gamepad" else "Keyboard"
end

-- How `key` reads on a badge. Roblox has no text for some, such as LeftShift, and says "ButtonLT" of a
-- gamepad's: what is left is what is printed on the key.
local function textOf(deps: ClientContext.ClientDeps, key: Enum.KeyCode): string
	local known = if deps.keyText then deps.keyText(key) else ""
	local name = if known == "" then key.Name else known
	return (string.gsub(string.gsub(name, "^Button(.+)$", "%1"), "^Left(.+)$", "%1"))
end

-- What to press for `action` on `device`, or nil on touch or when it has no key there.
function KeyNames.viewOf(
	deps: ClientContext.ClientDeps,
	device: Device,
	action: InputTypes.GameAction | InputTypes.InterfaceAction
): InputTypes.KeyHintView?
	local binding = bindings[action]
	if binding == nil or device == "Touch" then
		return nil
	end
	local key = if device == "Gamepad" then binding.Gamepad else binding.Keyboard
	if key == nil then
		return nil
	end
	-- A key of the keyboard reads best as its letter.
	local image = if device == "Gamepad" and deps.keyImage then deps.keyImage(key) else ""
	return { text = textOf(deps, key), image = if image == "" then nil else image }
end

return KeyNames
