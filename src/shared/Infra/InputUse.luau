--!strict
-- InputUse: tells what the player has just moved the interface with, a pointer or the gamepad, and when
-- the window of the game loses the focus. PreferredInput does not tell a finger on the screen of a
-- tablet with a gamepad in use, nor the mouse beside it. And when they take the game: press something, or move a stick or the wheel.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local InputTypes = require(script.Parent.Parent.Types.Input)

-- How far a stick has to go to count: one at rest is never quite still.
local DEAD_ZONE = 0.3
-- Every kind of gamepad has "Gamepad" and its number for a name.
local GAMEPAD = "^Gamepad%d$"

-- What a gamepad tells little by little, and also at rest: its sticks and its triggers.
local ANALOG: { [Enum.KeyCode]: boolean } = {
	[Enum.KeyCode.Thumbstick1] = true,
	[Enum.KeyCode.Thumbstick2] = true,
	[Enum.KeyCode.ButtonL2] = true,
	[Enum.KeyCode.ButtonR2] = true,
}
table.freeze(ANALOG)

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
		local walks = keyCode == Enum.KeyCode.Thumbstick1
		if (walks or keyCode == Enum.KeyCode.Thumbstick2) and position.Magnitude < DEAD_ZONE then
			return nil
		end
		return if walks then "Stick" else "Gamepad"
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

-- Whether an input that began or changed is the player walking or looking around, or about to: the mouse
-- that only moves is not.
function InputUse.isTaken(
	inputType: Enum.UserInputType,
	keyCode: Enum.KeyCode,
	position: Vector3
): boolean
	if ANALOG[keyCode] then
		return position.Magnitude >= DEAD_ZONE
	end
	return inputType == Enum.UserInputType.Keyboard
		or inputType == Enum.UserInputType.Touch
		or inputType == Enum.UserInputType.MouseWheel
		or string.find(inputType.Name, "^MouseButton") ~= nil
		or string.find(inputType.Name, GAMEPAD) ~= nil
end

-- Calls `listener` each time the player takes the game. Returns how to stop.
function InputUse.onTaken(listener: () -> ()): () -> ()
	local function tell(input: InputObject)
		local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
		-- With the right button down since before, the mouse turns the camera.
		local isTurn = isMouse
			and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if isTurn or InputUse.isTaken(input.UserInputType, input.KeyCode, input.Position) then
			listener()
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

-- Calls `listener` each time the keyboard on the screen comes, moves or goes, with where its top is, in
-- the pixels of AbsolutePosition, or with nil without one. Returns how to stop.
function InputUse.onScreenKeyboard(listener: (top: number?) -> ()): () -> ()
	local function tell()
		local isUp = UserInputService.OnScreenKeyboardVisible
		local top = UserInputService.OnScreenKeyboardPosition.Y - GuiService:GetGuiInset().Y
		listener(if isUp then top else nil)
	end
	local moved = UserInputService:GetPropertyChangedSignal("OnScreenKeyboardPosition")
		:Connect(tell)
	local seen = UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Connect(tell)
	return function()
		moved:Disconnect()
		seen:Disconnect()
	end
end

return InputUse
