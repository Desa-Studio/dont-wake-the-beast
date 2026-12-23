--!strict
-- GameActions: builds the engine's input actions from Config/Input: one InputContext with a Bool
-- InputAction per action, each bound to its key and its gamepad button. The server puts the ones of
-- the game under every Player, where Server Authority reads input from (decision D61); the client
-- follows them, adds the touch buttons of its interface and builds the ones of the interface.
local Config = require(script.Parent.Parent.Config.Input)

local GameActions = {}

local function bindKey(action: InputAction, keyCode: Enum.KeyCode?)
	if keyCode then
		local binding = Instance.new("InputBinding")
		binding.KeyCode = keyCode
		binding.Parent = action
	end
end

-- A new action named `name` that answers to `binding`, not yet parented.
function GameActions.action(name: string, binding: Config.InterfaceBinding): InputAction
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	bindKey(action, binding.Keyboard)
	bindKey(action, binding.Gamepad)
	return action
end

-- Returns a new context with every game action of Config/Input, not yet parented.
function GameActions.build(): InputContext
	local context = Instance.new("InputContext")
	context.Name = Config.ContextName
	for _, entry in Config.Actions do
		GameActions.action(entry.Name, entry.Binding).Parent = context
	end
	return context
end

return GameActions
