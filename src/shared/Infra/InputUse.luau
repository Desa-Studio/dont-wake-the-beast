--!strict
-- InputUse: tells what the player has just moved the interface with, a pointer or the gamepad, and when
-- the window of the game loses the focus. PreferredInput does not tell a finger on the screen of a
-- tablet with a gamepad in use, nor the mouse beside it.
local UserInputService = game:GetService("UserInputService")

local InputTypes = require(script.Parent.Parent.Types.Input)

-- How far a stick has to go to count: one at rest is never quite still.
local DEAD_ZONE = 0.3
-- Every kind of gamepad has "Gamepad" and its number for a name.
local GAMEPAD = "^Gamepad%d$"

local InputUse = {}

local function kindOf(input: InputObject): InputTypes.InputKind?
	local inputType = input.UserInputType
	if inputType == Enum.UserInputType.Touch or inputType == Enum.UserInputType.MouseButton1 then
		return "Pointer"
	elseif inputType == Enum.UserInputType.MouseMovement then
		return if input.Delta.Magnitude > 0 then "Pointer" else nil
	elseif string.find(inputType.Name, GAMEPAD) then
		local isStick = input.KeyCode == Enum.KeyCode.Thumbstick1
			or input.KeyCode == Enum.KeyCode.Thumbstick2
		return if isStick and input.Position.Magnitude < DEAD_ZONE then nil else "Gamepad"
	end
	return nil
end

-- Calls `listener` with the kind of each input of a pointer or a gamepad. Returns how to stop.
function InputUse.onUsed(listener: (kind: InputTypes.InputKind) -> ()): () -> ()
	local function tell(input: InputObject)
		local kind = kindOf(input)
		if kind then
			listener(kind)
		end
	end
	local began = UserInputService.InputBegan:Connect(tell)
	local changed = UserInputService.InputChanged:Connect(tell)
	return function()
		began:Disconnect()
		changed:Disconnect()
	end
end

-- Calls `listener` when the window of the game loses the focus. Returns how to stop.
function InputUse.onWindowBlur(listener: () -> ()): () -> ()
	local connection = UserInputService.WindowFocusReleased:Connect(listener)
	return function()
		connection:Disconnect()
	end
end

return InputUse
