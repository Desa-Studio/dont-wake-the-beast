--!strict
-- Input: turns touch, keyboard and gamepad into game actions. The engine's input actions of the
-- game are the server's: it puts them under the Player, with their keys and gamepad buttons from
-- Config/Input, and Server Authority reads input only from those (decision D61). Input follows
-- them from whenever they reach the client and adds the touch buttons the interface hands over. It
-- also knows the device in use and tells the presses of the interface (decision D103).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Input)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local InputTypes = require(ReplicatedStorage.Shared.Types.Input)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local InterfaceActions = require(script.InterfaceActions)
local KeyNames = require(script.KeyNames)
local Presses = require(script.Presses)

type ClientContext = ClientContext.ClientContext
type GameAction = ClientContext.GameAction
type Signal<T...> = Packages.Signal<T...>

-- A touch button handed over for an action that has not reached the client yet.
type Waiting = { button: GuiButton, scope: Packages.Trove }

local actionBegan: Signal<GameAction> = Signal.new()
local actionEnded: Signal<GameAction> = Signal.new()
local interfaceBegan: Signal<InputTypes.InterfaceAction> = Signal.new()
local deviceChanged: Signal<InputTypes.Device> = Signal.new()

local Input = {}

Input.name = "Input"

-- Fires once when an action goes from released to pressed, on whatever device.
Input.ActionBegan = actionBegan
-- Fires once when that action is released.
Input.ActionEnded = actionEnded
-- Fires once per press of an action of the interface.
Input.InterfaceBegan = interfaceBegan
-- Fires with the device the player changed to.
Input.DeviceChanged = deviceChanged

-- Under which instance the server puts the actions: the local Player in the game.
local owner: Instance
local deps: ClientContext.ClientDeps
local device: InputTypes.Device = "Keyboard"
-- The actions of the interface, once started and where there is a place for them.
local interface: InterfaceActions.Handle? = nil
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local actions: { [GameAction]: InputAction } = {}
local started = false
local adopted = false
-- The touch buttons bindButton follows, by the action each presses.
local followed: { [GuiButton]: { [GameAction]: boolean } } = {}
-- The touch buttons waiting for their action to arrive, by action.
local waiting: { [GameAction]: { Waiting } } = {}

-- Whether `name` is one of the game actions of Config/Input.
local function isGameAction(name: string): boolean
	for _, entry in Config.Actions do
		if entry.Name == name then
			return true
		end
	end
	return false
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

-- Starts listening to the server's `action` of the game action `name`, once, and binds the
-- touch buttons that were waiting for it. When the server corrects the last steps, the engine plays them
-- again and tells their presses again, also those of a tap that is over: with 200 ms of ping, 19 taps
-- counted 36. What it tells while it does so is left out; what the device does it always tells apart.
local function attach(name: GameAction, action: InputAction)
	if actions[name] then
		return
	end
	actions[name] = action
	local function isReplay(): boolean
		return deps.isResimulating ~= nil and deps.isResimulating()
	end
	connections:Connect(action.Pressed, function()
		if not isReplay() and Presses.begin(name) then
			actionBegan:Fire(name)
		end
	end)
	connections:Connect(action.Released, function()
		if not isReplay() and Presses.finish(name) then
			actionEnded:Fire(name)
		end
	end)
	local list = waiting[name] or {}
	waiting[name] = nil
	for _, entry in list do
		follow(action, entry.button, entry.scope)
	end
end

-- Attaches `child` if it is the action of a game action.
local function consider(child: Instance)
	if not child:IsA("InputAction") then
		return
	end
	for _, entry in Config.Actions do
		if entry.Name == child.Name then
			attach(entry.Name, child)
		end
	end
end

-- Follows the server's context of the game: the actions it holds and those that reach it later.
local function adopt(context: Instance)
	if adopted or context.Name ~= Config.ContextName or not context:IsA("InputContext") then
		return
	end
	adopted = true
	connections:Connect(context.ChildAdded, consider)
	for _, child in context:GetChildren() do
		consider(child)
	end
end

-- Stores dependencies and creates state. Must not yield.
function Input.init(context: ClientContext)
	deps = context.deps
	owner = assert(deps.inputOwner, "Input: deps.inputOwner is missing")
	device = KeyNames.deviceOf(deps)
end

-- Ends every action that began: whatever was held stays behind with the device, or with the window.
local function releaseAll()
	for _, name in Presses.all() do
		Input.release(name)
	end
end

-- Looks again at which device the player uses. Roblox may tell of a change that is none.
local function lookAtDevice()
	local now = KeyNames.deviceOf(deps)
	if now ~= device then
		device = now
		releaseAll()
		deviceChanged:Fire(now)
	end
end

-- Warns, once, if the server's actions take longer than ArrivalSeconds: without them no key of the
-- game does anything, and nothing else would say why.
local function watchArrival()
	local clock, frame = deps.clock, deps.frame
	if adopted or not (clock and frame) then
		return
	end
	local since = clock()
	local watch = connections:Extend()
	watch:Connect(frame, function()
		debug.profilebegin("Input")
		local late = clock() - since >= Config.ArrivalSeconds
		if late and not adopted then
			Log.warn(
				Input.name,
				`no {Config.ContextName} from the server: no key of the game works`
			)
		end
		if late or adopted then
			connections:Remove(watch)
		end
		debug.profileend()
	end)
end

-- Follows the server's actions under the owner, now or whenever they arrive; it never waits, so
-- the controllers after it start at once. Runs once: listening twice would fire every press twice.
function Input.start()
	if started then
		error("Input.start: already started", 2)
	end
	started = true
	connections:Connect(owner.ChildAdded, adopt)
	local present = owner:FindFirstChild(Config.ContextName)
	if present then
		adopt(present)
	end
	watchArrival()
	if deps.interfaceOwner then
		interface = InterfaceActions.new(deps.interfaceOwner, connections, function(action)
			interfaceBegan:Fire(action)
		end)
	end
	if deps.onPreferredInput then
		local stop = deps.onPreferredInput(lookAtDevice)
		connections:Add(function()
			stop()
		end)
	end
	if deps.onWindowBlur then
		local stop = deps.onWindowBlur(releaseAll)
		connections:Add(function()
			stop()
		end)
	end
	lookAtDevice()
end

-- The device the player uses now.
function Input.device(): InputTypes.Device
	return device
end

-- What to press for `action` on that device, or nil on touch or without a key.
function Input.hintFor(action: GameAction | InputTypes.InterfaceAction): InputTypes.KeyHintView?
	return KeyNames.viewOf(deps, device, action)
end

-- Says whether there is a `reason` to go back: without any, Back leaves its key and its button alone.
function Input.setBack(reason: InputTypes.BackReason, on: boolean)
	if interface then
		interface.setBack(reason, on)
	end
end

-- Makes `button` press and release `action`, for touch screens. The interface calls this with
-- each button it draws for an action, placed or not yet, before or after the server's actions
-- arrive; a pair is bound once, and only while the button is in the game.
function Input.bindButton(action: GameAction, button: GuiButton)
	if not isGameAction(action) then
		error(`Input.bindButton: no action "{action}" in Config/Input`, 2)
	end
	local byAction = followed[button] or {}
	if byAction[action] then
		return
	end
	byAction[action] = true
	followed[button] = byAction
	local scope = connections:Extend()
	local entry: Waiting = { button = button, scope = scope }
	scope:Add(function()
		byAction[action] = nil
		if next(byAction) == nil then
			followed[button] = nil
		end
		local list = waiting[action]
		local index = list and table.find(list, entry)
		if list and index then
			table.remove(list, index)
		end
	end)
	scope:Connect(button.Destroying, function()
		connections:Remove(scope)
	end)
	local target = actions[action]
	if target then
		follow(target, button, scope)
	else
		local list = waiting[action] or {}
		table.insert(list, entry)
		waiting[action] = list
	end
end

-- Ends `action` for the game if it began; ActionEnded fires at once. The interface calls this
-- when it hides the button of an action, which may be under a finger or a held key at that moment.
-- The engine's state is left to the device: the next press after the device lets go begins the
-- action again. Writing it from code instead (a Scriptable binding firing false) was seen in
-- Studio to leave Capture pressed after the key went up (decision D61).
function Input.release(action: GameAction)
	if Presses.finish(action) then
		actionEnded:Fire(action)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.InputController = Input

return controller
