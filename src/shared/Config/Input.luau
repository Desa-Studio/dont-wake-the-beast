--!strict
-- Input: the game's input actions, under which context they go, and which key and which gamepad
-- button each answers to. The server builds them under every Player (decision D61); the touch
-- button of an action is a piece of the interface, which hands it to the Input controller.
local ClientContext = require(script.Parent.Parent.Types.ClientContext)

export type Binding = { read Keyboard: Enum.KeyCode, read Gamepad: Enum.KeyCode }

-- One game action with its bindings.
export type Action = { read Name: ClientContext.GameAction, read Binding: Binding }

export type InputConfig = {
	-- The name of the InputContext that holds the actions under each Player.
	read ContextName: string,
	read Capture: Binding,
	read Sprint: Binding,
	read Calm: Binding,
	read SaveBeast: Binding,
	-- Every game action, in the order they are built: the one list the server builds from.
	read Actions: { Action },
}

-- Provisional: the keys are a first guess until the playtests of sprint 2.
local CAPTURE: Binding = table.freeze({ Keyboard = Enum.KeyCode.E, Gamepad = Enum.KeyCode.ButtonX })
local SPRINT: Binding =
	table.freeze({ Keyboard = Enum.KeyCode.LeftShift, Gamepad = Enum.KeyCode.ButtonL2 })
local CALM: Binding = table.freeze({ Keyboard = Enum.KeyCode.Q, Gamepad = Enum.KeyCode.ButtonY })
-- Asks for the Second Chance on offer. It has a button of its own so that nobody has to move the focus
-- there in 5 s, nor finds it there when they press A to jump.
local SAVE_BEAST: Binding =
	table.freeze({ Keyboard = Enum.KeyCode.R, Gamepad = Enum.KeyCode.ButtonR1 })

local ACTIONS: { Action } = {
	{ Name = "Capture", Binding = CAPTURE },
	{ Name = "Sprint", Binding = SPRINT },
	{ Name = "Calm", Binding = CALM },
	{ Name = "SaveBeast", Binding = SAVE_BEAST },
}
for _, entry in ACTIONS do
	table.freeze(entry)
end
table.freeze(ACTIONS)

local Input: InputConfig = table.freeze({
	ContextName = "GameActions",
	Capture = CAPTURE,
	Sprint = SPRINT,
	Calm = CALM,
	SaveBeast = SAVE_BEAST,
	Actions = ACTIONS,
})

return Input
