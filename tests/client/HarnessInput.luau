--!strict
-- HarnessInput: the part of ClientHarness that stands in for the device of the player: which one they
-- use, how its keys are called, the focus of the gamepad and the presses of the interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

-- What it reads and writes of a ClientHarness.Harness, whose fields say what each one is.
type State = {
	savedQuality: number?,
	-- Where a point of the world is on the screen: unless a spec sets it, no two are near each other.
	toScreen: ((point: Vector3) -> Vector2?)?,
	toCamera: ((point: Vector3) -> Vector3?)?,
	preferredInput: Enum.PreferredInput,
	inputListeners: { [() -> ()]: boolean },
	interfaceOwner: Folder,
	hasKeyImages: boolean,
	-- Whether the engine is playing the last steps again, as after a correction of the server.
	isResimulating: boolean,
	useListeners: { [(kind: ClientContext.InputKind) -> ()]: boolean },
	blurListeners: { [() -> ()]: boolean },
	takeListeners: { [() -> ()]: boolean },
	keyboardListeners: { [(top: number?) -> ()]: boolean },
	selected: GuiObject?,
	touchControls: { boolean },
	folds: number,
}

local HarnessInput = {}

local function toScreenOf(harness: State): (point: Vector3) -> Vector2?
	return function(point: Vector3): Vector2?
		local toScreen = harness.toScreen
		-- One under the other, so that none covers another.
		return if toScreen then toScreen(point) else Vector2.new(0, point.X * 1000)
	end
end

-- Has a listener in `listeners` until what it returns is called.
local function listenersOf<T>(listeners: { [T]: boolean }): (listener: T) -> () -> ()
	return function(listener: T): () -> ()
		listeners[listener] = true
		return function()
			listeners[listener] = nil
		end
	end
end

-- The device in use, its keys and the focus of the gamepad.
function HarnessInput.deviceOf(harness: State)
	return {
		toScreen = toScreenOf(harness),
		toCamera = function(point: Vector3): Vector3?
			local toCamera = harness.toCamera
			return if toCamera then toCamera(point) else nil
		end,
		savedQuality = function(): number?
			return harness.savedQuality
		end,
		preferredInput = function(): Enum.PreferredInput
			return harness.preferredInput
		end,
		onPreferredInput = function(listener: () -> ()): () -> ()
			harness.inputListeners[listener] = true
			return function()
				harness.inputListeners[listener] = nil
			end
		end,
		-- The name of a key stands in for its text and for its picture.
		keyText = function(key: Enum.KeyCode): string
			return key.Name
		end,
		keyImage = function(key: Enum.KeyCode): string
			return if harness.hasKeyImages then key.Name else ""
		end,
		setTouchControls = function(on: boolean)
			table.insert(harness.touchControls, on)
		end,
		isResimulating = function(): boolean
			return harness.isResimulating
		end,
		onInputUsed = listenersOf(harness.useListeners),
		onInputTaken = listenersOf(harness.takeListeners),
		onScreenKeyboard = listenersOf(harness.keyboardListeners),
		onWindowBlur = listenersOf(harness.blurListeners),
		select = function(object: GuiObject?)
			harness.selected = object
		end,
		selected = function(): GuiObject?
			return harness.selected
		end,
	}
end

-- The player starts using `device`, as the engine reports it.
function HarnessInput.setPreferredInput(harness: State, device: Enum.PreferredInput)
	harness.preferredInput = device
	for listener in table.clone(harness.inputListeners) do
		listener()
	end
end

-- The player moves the mouse, touches the screen or presses something on the gamepad.
function HarnessInput.use(harness: State, kind: ClientContext.InputKind)
	for listener in table.clone(harness.useListeners) do
		listener(kind)
	end
end

-- The player presses something, or moves a stick or the wheel: they want to walk or to look around.
function HarnessInput.take(harness: State)
	for listener in table.clone(harness.takeListeners) do
		listener()
	end
end

-- The window of the game loses the focus.
function HarnessInput.blur(harness: State)
	for listener in table.clone(harness.blurListeners) do
		listener()
	end
end

-- Presses and lets go of `action`, one of the interface, the way its key does.
function HarnessInput.press(harness: State, action: ClientContext.InterfaceAction)
	local found = harness.interfaceOwner:FindFirstChild(action, true)
	assert(found and found:IsA("InputAction"), `expected an InputAction named {action}`)
	local key = Instance.new("InputBinding")
	key.Type = Enum.InputBindingType.Scriptable
	key.Parent = found
	for _, down in { true, false } do
		key:Fire(down)
		-- The engine delivers the change on the next resumption point.
		task.wait()
	end
	key:Destroy()
end

return HarnessInput
