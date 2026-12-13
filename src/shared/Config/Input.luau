--!strict
-- Input: which key and which gamepad button each game action answers to. The touch button of an
-- action is a piece of the interface, which hands it to the Input controller.

export type Binding = { read Keyboard: Enum.KeyCode, read Gamepad: Enum.KeyCode }

export type InputConfig = {
	read Capture: Binding,
	read Sprint: Binding,
	read Calm: Binding,
}

-- Provisional: the keys are a first guess until the playtests of sprint 2.
local Input: InputConfig = table.freeze({
	Capture = table.freeze({ Keyboard = Enum.KeyCode.E, Gamepad = Enum.KeyCode.ButtonX }),
	Sprint = table.freeze({ Keyboard = Enum.KeyCode.LeftShift, Gamepad = Enum.KeyCode.ButtonL2 }),
	Calm = table.freeze({ Keyboard = Enum.KeyCode.Q, Gamepad = Enum.KeyCode.ButtonY }),
})

return Input
