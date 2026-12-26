--!strict
-- Tests for Input: a press on any device becomes one game action that began and then ended.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GameActions = require(ReplicatedStorage.Shared.Infra.GameActions)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local ACTIONS: { ClientContext.GameAction } = { "Capture", "Sprint", "Calm", "SaveBeast" }

local Input: ClientContext.InputController
local owner: Folder
local began: { string }
local ended: { string }

-- The engine action behind a game action, as the server built it under the owner.
local function actionOf(name: string): InputAction
	local action = owner:FindFirstChild(name, true)
	assert(action and action:IsA("InputAction"), `expected an InputAction named {name}`)
	return action
end

-- Presses and releases `name` the way a device would, through a binding a script can fire.
local function press(name: string, down: boolean)
	local binding = Instance.new("InputBinding")
	binding.Type = Enum.InputBindingType.Scriptable
	binding.Parent = actionOf(name)
	binding:Fire(down)
	-- The engine may deliver the change on the next resumption point.
	task.wait()
	binding:Destroy()
end

-- Every engine binding under the action of `name`: keys, gamepad buttons and touch buttons.
local function bindingsOf(name: string): { InputBinding }
	local found = {}
	for _, child in actionOf(name):GetChildren() do
		if child:IsA("InputBinding") then
			table.insert(found, child)
		end
	end
	return found
end

-- A touch button placed in the game, as the interface's buttons are once mounted.
local function placedButton(): TextButton
	local button = Instance.new("TextButton")
	button.Parent = owner
	return button
end

beforeEach(function()
	jest.resetModules()
	Input = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Input)
	owner = Instance.new("Folder")
	-- What the server puts under every Player (decision D61).
	GameActions.build().Parent = owner
	owner.Parent = ReplicatedStorage
	began, ended = {}, {}
	Lifecycle.run({ Input }, { inputOwner = owner })
	Input.ActionBegan:Connect(function(action: ClientContext.GameAction)
		table.insert(began, action)
	end)
	Input.ActionEnded:Connect(function(action: ClientContext.GameAction)
		table.insert(ended, action)
	end)
end)

afterEach(function()
	owner:Destroy()
end)

describe("Input bindings", function()
	it("uses the actions the server put under the player and makes none of its own", function()
		local contexts = {}
		for _, child in owner:GetDescendants() do
			if child:IsA("InputContext") or child:IsA("InputAction") then
				table.insert(contexts, child.Name)
			end
		end
		table.sort(contexts)

		expect(contexts).toEqual({ "Calm", "Capture", "GameActions", "SaveBeast", "Sprint" })
	end)

	it("binds a touch button to the action it is given", function()
		local button = placedButton()

		Input.bindButton("Capture", button)

		local bound = false
		for _, child in actionOf("Capture"):GetChildren() do
			bound = bound or (child:IsA("InputBinding") and child.UIButton == button)
		end
		expect(bound).toBe(true)
		button:Destroy()
	end)

	it("refuses to boot without an owner for its actions", function()
		jest.resetModules()
		local fresh = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Input)

		expect(function()
			Lifecycle.run({ fresh }, {})
		end).toThrow("deps.inputOwner is missing")
	end)
end)

describe("Input.bindButton guards", function()
	it("binds the same button to the same action once", function()
		local button = placedButton()

		Input.bindButton("Capture", button)
		Input.bindButton("Capture", button)

		local withButton = 0
		for _, binding in bindingsOf("Capture") do
			if binding.UIButton == button then
				withButton += 1
			end
		end
		expect(withButton).toBe(1)
		button:Destroy()
	end)

	it("drops the binding of a button that is destroyed", function()
		local before = #bindingsOf("Capture")
		local button = placedButton()
		Input.bindButton("Capture", button)

		button:Destroy()
		-- Destroying reaches Input on the next resumption point.
		task.wait()

		expect(#bindingsOf("Capture")).toBe(before)
	end)
end)

describe("Input.bindButton outside the game", function()
	it("binds a button only while it is in the game", function()
		local before = #bindingsOf("Capture")
		local button = Instance.new("TextButton")

		Input.bindButton("Capture", button)
		task.wait()
		expect(#bindingsOf("Capture")).toBe(before)

		button.Parent = owner
		task.wait()
		expect(#bindingsOf("Capture")).toBe(before + 1)

		button.Parent = nil
		task.wait()
		expect(#bindingsOf("Capture")).toBe(before)
		button:Destroy()
	end)

	it("leaves no binding for a button that is already destroyed", function()
		local before = #bindingsOf("Capture")
		local button = placedButton()
		button:Destroy()

		Input.bindButton("Capture", button)
		task.wait()

		expect(#bindingsOf("Capture")).toBe(before)
	end)
end)

describe("Input lifecycle", function()
	it("throws when started twice", function()
		expect(function()
			Input.start()
		end).toThrow("Input.start: already started")
	end)
end)

describe("Input signals", function()
	it(
		"fires ActionBegan and ActionEnded once per press, from touch, keyboard and gamepad",
		function()
			for _, name in ACTIONS do
				began, ended = {}, {}

				press(name, true)
				expect(began).toEqual({ name })
				expect(ended).toEqual({})

				press(name, false)
				expect(began).toEqual({ name })
				expect(ended).toEqual({ name })
			end
		end
	)
end)

describe("Input.release", function()
	it("lets go of an action that a binding still holds down", function()
		local binding = Instance.new("InputBinding")
		binding.Type = Enum.InputBindingType.Scriptable
		binding.Parent = actionOf("Capture")
		binding:Fire(true)
		task.wait()

		Input.release("Capture")
		-- The engine delivers the release a few resumption points later.
		Stage.waitFor(function()
			return #ended > 0
		end)

		expect(began).toEqual({ "Capture" })
		expect(ended).toEqual({ "Capture" })
		binding:Destroy()
	end)

	it("does nothing to an action nobody holds", function()
		Input.release("Capture")
		-- Time for the engine to deliver a release, which must not come.
		Stage.pass(10)

		expect(#ended).toBe(0)
	end)
end)

describe("Input.release under a held key", function()
	-- Seen in Studio: after a capture released Capture under a held E, letting go of E left the
	-- action pressed and the next press began nothing. The device's state is the device's.
	it("ends the action and leaves the key to say when it lets go and presses again", function()
		local key = Instance.new("InputBinding")
		key.Type = Enum.InputBindingType.Scriptable
		key.Parent = actionOf("Capture")
		key:Fire(true)
		task.wait()

		Input.release("Capture")
		Stage.waitFor(function()
			return #ended > 0
		end)
		expect(ended).toEqual({ "Capture" })
		expect(actionOf("Capture"):GetState()).toBe(true)

		key:Fire(false)
		expect(Stage.waitFor(function()
			return actionOf("Capture"):GetState() == false
		end)).toBe(true)
		-- The engine's Released reaches Input on the next resumption point.
		task.wait()
		expect(ended).toEqual({ "Capture" })
		key:Fire(true)
		Stage.waitFor(function()
			return #began > 1
		end)
		key:Fire(false)
		Stage.waitFor(function()
			return #ended > 1
		end)

		expect(began).toEqual({ "Capture", "Capture" })
		expect(ended).toEqual({ "Capture", "Capture" })
		expect(actionOf("Capture"):GetState()).toBe(false)
		key:Destroy()
	end)
end)
