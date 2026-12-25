--!strict
-- Input: what the player asks for with a finger, a key or a gamepad, and what the interface shows of
-- it. The controller that turns the ones into the others is Controllers/Input.
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- What the player can ask for besides moving.
export type GameAction = "Capture" | "Sprint" | "Calm" | "SaveBeast"

export type PanelName =
	"Pen"
	| "Upgrades"
	| "FullPen"
	| "Rebirth"
	| "Biomes"
	| "Shop"
	| "Index"
	| "Settings"
	| "Codes"
	| "More"
	| "Peddler"

-- What the interface answers to by itself: going back, entering the menu, the button of the cart, the one
-- of the Energy Drink, and each panel.
export type InterfaceAction = "Back" | "Menu" | "Cart" | "Drink" | PanelName

export type Device = "Touch" | "Keyboard" | "Gamepad"

-- What the player just moved the interface with: a mouse or a finger, the gamepad, or the stick of it that also
-- walks.
export type InputKind = "Pointer" | "Gamepad" | "Stick"

-- What names an action on a device: its picture, when Roblox has one, and its text.
export type KeyHintView = { read text: string?, read image: string? }

-- What a press of Back lets go of: the open panel, the focus of the gamepad in the menu, or the offer to save a
-- beast.
export type BackReason = "Panel" | "Focus" | "Offer"

export type InputApi = {
	-- Each fires once per press, whatever the device: when it begins and when it ends.
	read ActionBegan: Signal<GameAction>,
	read ActionEnded: Signal<GameAction>,
	-- Fires once per press of an action of the interface.
	read InterfaceBegan: Signal<InterfaceAction>,
	-- The device in use, and a signal with the new one when the player changes it.
	read device: () -> Device,
	read DeviceChanged: Signal<Device>,
	-- What to press for `action` on the device in use, or nil on touch or without a key.
	read hintFor: (action: GameAction | InterfaceAction) -> KeyHintView?,
	-- Says whether there is a `reason` to go back: without any, Back does nothing and leaves its key
	-- and its button to the game.
	read setBack: (reason: BackReason, on: boolean) -> (),
	-- Makes a button of the interface press and release an action, for touch screens.
	read bindButton: (action: GameAction, button: GuiButton) -> (),
	-- Ends an action for the game if it began, such as one under a button that hides; the engine's
	-- state stays the device's, and the next press after it lets go begins the action again.
	read release: (action: GameAction) -> (),
}

return {}
