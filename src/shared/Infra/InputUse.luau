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

-- What moved the interface, from the fields of an InputObject; nil for the keyboard and for what did
-- not really move.
function InputUse.kindOf(
	inputType: Enum.UserInputType,
	keyCode: Enum.KeyCode,
	delta: Vector3,
	position: Vector3
): InputTypes.InputKind?
	if inputType == Enum.UserInputType.Touch or inputType == Enum.UserInputType.MouseButton1 then
		return "Pointer"
	elseif inputType == Enum.UserInputType.MouseMovement then
		return if delta.Magnitude > 0 then "Pointer" else nil
	elseif string.find(inputType.Name, GAMEPAD) then
		local isStick = keyCode == Enum.KeyCode.Thumbstick1 or keyCode == Enum.KeyCode.Thumbstick2
		return if isStick and position.Magnitude < DEAD_ZONE then nil else "Gamepad"
	end
	return nil
end

-- Calls `listener` with the kind of each input of a pointer or a gamepad. Returns how to stop.
function InputUse.onUsed(listener: (kind: InputTypes.InputKind) -> ()): () -> ()
	local function tell(input: InputObject)
		local kind =
			InputUse.kindOf(input.UserInputType, input.KeyCode, input.Delta, input.Position)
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
