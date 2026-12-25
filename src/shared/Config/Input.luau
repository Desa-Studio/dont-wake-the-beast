--!strict
-- Input: the actions of the player, under which context they go, and which key and which gamepad
-- button each answers to (decision D103). The server builds those of the game under every Player
-- (decision D61); the client, those of the interface. One key never does two things.
local InputTypes = require(script.Parent.Parent.Types.Input)

export type Binding = { read Keyboard: Enum.KeyCode, read Gamepad: Enum.KeyCode }
-- An action of the interface may have no key, or no button.
export type InterfaceBinding = { read Keyboard: Enum.KeyCode?, read Gamepad: Enum.KeyCode? }

-- One game action with its bindings.
export type Action = { read Name: InputTypes.GameAction, read Binding: Binding }

-- One action of the interface with its bindings.
export type InterfaceRow = { read Name: InputTypes.InterfaceAction, read Binding: InterfaceBinding }

-- A context of input actions: which wins when two answer to one key, and whether it keeps the key.
export type Context = { read Name: string, read Priority: number, read Sink: boolean }

export type InputConfig = {
	-- The name of the InputContext that holds the actions of the game under each Player.
	read ContextName: string,
	-- Every game action, in the order they are built: the one list the server builds from.
	read Actions: { Action },
	-- Every action of the interface: the one list the client builds from.
	read Interface: { InterfaceRow },
	-- The context of the interface and the one of Back, which goes over the game's.
	read InterfaceContext: Context,
	read BackContext: Context,
	-- How long the server's context may take to arrive before the client warns.
	read ArrivalSeconds: number,
}

local KEY = Enum.KeyCode

local ACTIONS: { Action } = {
	{ Name = "Capture", Binding = { Keyboard = KEY.E, Gamepad = KEY.ButtonX } },
	{ Name = "Sprint", Binding = { Keyboard = KEY.LeftShift, Gamepad = KEY.ButtonL2 } },
	{ Name = "Calm", Binding = { Keyboard = KEY.Q, Gamepad = KEY.ButtonY } },
	-- Asks for the Second Chance on offer. It has a button of its own so that nobody has to move the
	-- focus there in 5 s, nor finds it there when they press A to jump.
	{ Name = "SaveBeast", Binding = { Keyboard = KEY.R, Gamepad = KEY.ButtonR1 } },
}

local INTERFACE: { InterfaceRow } = {
	{ Name = "Back", Binding = { Keyboard = KEY.X, Gamepad = KEY.ButtonB } },
	-- Goes through the buttons of the HUD: the way to the ones without a button, such as the cart's. The key
	-- is the one Roblox uses for that (decision D121).
	{ Name = "Menu", Binding = { Keyboard = KEY.BackSlash, Gamepad = KEY.DPadUp } },
	-- What the button of the cart offers and the Energy Drink on offer, with no focus in between (spec 007,
	-- J2). A gamepad has no button left for them: it goes through the menu.
	{ Name = "Cart", Binding = { Keyboard = KEY.F } },
	{ Name = "Drink", Binding = { Keyboard = KEY.G } },
	{ Name = "Pen", Binding = { Keyboard = KEY.One } },
	{ Name = "Upgrades", Binding = { Keyboard = KEY.Two } },
	{ Name = "Rebirth", Binding = { Keyboard = KEY.Three } },
	{ Name = "Biomes", Binding = { Keyboard = KEY.Four } },
	{ Name = "Shop", Binding = { Keyboard = KEY.Five } },
	{ Name = "Index", Binding = { Keyboard = KEY.Six } },
	{ Name = "Settings", Binding = { Keyboard = KEY.Seven } },
	{ Name = "Codes", Binding = { Keyboard = KEY.Eight } },
}
for _, entry in ACTIONS do
	table.freeze(entry.Binding)
	table.freeze(entry)
end
for _, entry in INTERFACE do
	table.freeze(entry.Binding)
	table.freeze(entry)
end
table.freeze(ACTIONS)
table.freeze(INTERFACE)

local Input: InputConfig = table.freeze({
	ContextName = "GameActions",
	Actions = ACTIONS,
	Interface = INTERFACE,
	InterfaceContext = table.freeze({ Name = "InterfaceActions", Priority = 1000, Sink = false }),
	BackContext = table.freeze({ Name = "BackActions", Priority = 2000, Sink = true }),
	ArrivalSeconds = 10,
})

return Input
