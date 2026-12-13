--!strict
-- Input: turns touch, keyboard and gamepad into game actions. It owns the engine's input actions
-- of the game: one per action, with its key and its gamepad button from Config/Input and the
-- touch buttons the interface hands over. Server Authority reads input through these actions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Input)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ClientContext = ClientContext.ClientContext
type GameAction = ClientContext.GameAction
type Signal<T...> = Packages.Signal<T...>

local CONTEXT_NAME = "GameActions"
-- How long a release binding stays, long enough for the engine to read it.
local RELEASE_SECONDS = 1

local actionBegan: Signal<GameAction> = Signal.new()
local actionEnded: Signal<GameAction> = Signal.new()

local Input = {}

Input.name = "Input"

-- Fires once when an action goes from released to pressed, on whatever device.
Input.ActionBegan = actionBegan
-- Fires once when that action is released.
Input.ActionEnded = actionEnded

-- Under which instance the actions live: the engine reads input from the actions of a Player.
local owner: Instance
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local actions: { [GameAction]: InputAction } = {}
local started = false
-- The touch buttons bindButton follows, by the action each presses.
local followed: { [GuiButton]: { [GameAction]: boolean } } = {}

local function bindKey(action: InputAction, keyCode: Enum.KeyCode)
	local binding = Instance.new("InputBinding")
	binding.KeyCode = keyCode
	binding.Parent = action
end

local function build(name: GameAction, binding: Config.Binding, parent: InputContext)
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	bindKey(action, binding.Keyboard)
	bindKey(action, binding.Gamepad)
	connections:Connect(action.Pressed, function()
		actionBegan:Fire(name)
	end)
	connections:Connect(action.Released, function()
		actionEnded:Fire(name)
	end)
	action.Parent = parent
	actions[name] = action
end

-- Stores dependencies and creates state. Must not yield.
function Input.init(context: ClientContext)
	owner = assert(context.deps.inputOwner, "Input: deps.inputOwner is missing")
end

-- Builds the actions under the owner and starts listening to them. Runs once: a second set of
-- actions would fire every press twice.
function Input.start()
	if started then
		error("Input.start: already started", 2)
	end
	started = true
	local inputContext = Instance.new("InputContext")
	inputContext.Name = CONTEXT_NAME
	build("Capture", Config.Capture, inputContext)
	build("Sprint", Config.Sprint, inputContext)
	build("Calm", Config.Calm, inputContext)
	inputContext.Parent = owner
	connections:Add(inputContext)
end

-- Keeps a binding from `button` to `target` while the button is in the game, and none while it
-- is not: a button never placed, or already destroyed, leaves nothing behind it.
local function follow(target: InputAction, button: GuiButton, scope: Packages.Trove)
	local binding: InputBinding? = nil
	local function sync()
		local isPlaced = button:IsDescendantOf(game)
		if isPlaced and binding == nil then
			local made = Instance.new("InputBinding")
			made.UIButton = button
			made.Parent = target
			binding = scope:Add(made)
		elseif not isPlaced and binding then
			scope:Remove(binding)
			binding = nil
		end
	end
	scope:Connect(button.AncestryChanged, sync)
	sync()
end

-- Makes `button` press and release `action`, for touch screens. The interface calls this with
-- each button it draws for an action, placed or not yet; a pair is bound once, and only while
-- the button is in the game.
function Input.bindButton(action: GameAction, button: GuiButton)
	local target = actions[action]
	if target == nil then
		-- The actions exist from `start` on; before that, or for another name, there is none.
		error(`Input.bindButton: no action "{action}" yet; call it after Input.start`, 2)
	end
	local byAction = followed[button] or {}
	if byAction[action] then
		return
	end
	byAction[action] = true
	followed[button] = byAction
	local scope = connections:Extend()
	scope:Add(function()
		byAction[action] = nil
		if next(byAction) == nil then
			followed[button] = nil
		end
	end)
	scope:Connect(button.Destroying, function()
		connections:Remove(scope)
	end)
	follow(target, button, scope)
end

-- Lets go of `action` if anything holds it down; ActionEnded fires then. The interface calls this
-- when it hides the button of an action, which may be under a finger at that moment.
function Input.release(action: GameAction)
	local target = actions[action]
	if target == nil then
		return
	end
	-- A binding that only code fires: a new one firing false lets go of the action whatever
	-- binding pressed it, which a button hidden under a finger may never do.
	local releaser = Instance.new("InputBinding")
	releaser.Name = "Release"
	releaser.Type = Enum.InputBindingType.Scriptable
	releaser.Parent = target
	releaser:Fire(false)
	-- Kept until the engine has read it.
	task.delay(RELEASE_SECONDS, releaser.Destroy, releaser)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.InputController = Input

return controller
