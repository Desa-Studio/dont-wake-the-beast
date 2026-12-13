--!strict
-- GameActions: builds the engine's input actions of the game from Config/Input: one InputContext
-- with a Bool InputAction per game action, each bound to its key and its gamepad button. The
-- server puts one under every Player, where Server Authority reads input from (decision D61); the
-- client only follows it and adds the touch buttons of its interface.
local Config = require(script.Parent.Parent.Config.Input)

local GameActions = {}

local function bindKey(action: InputAction, keyCode: Enum.KeyCode)
	local binding = Instance.new("InputBinding")
	binding.KeyCode = keyCode
	binding.Parent = action
end

-- Returns a new context with every action of Config/Input, not yet parented.
function GameActions.build(): InputContext
	local context = Instance.new("InputContext")
	context.Name = Config.ContextName
	for _, entry in Config.Actions do
		local action = Instance.new("InputAction")
		action.Name = entry.Name
		action.Type = Enum.InputActionType.Bool
		bindKey(action, entry.Binding.Keyboard)
		bindKey(action, entry.Binding.Gamepad)
		action.Parent = context
	end
	return context
end

return GameActions
