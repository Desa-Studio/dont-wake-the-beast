--!strict
-- Tests for Input while the server's actions are on their way: the server puts them under the
-- Player (decision D61), and they may reach the client after Input started.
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

local Input: ClientContext.InputController
local owner: Folder
local began: { string }

-- Whether `button` is bound to the action `name` under the owner.
local function isBound(name: string, button: GuiButton): boolean
	local action = owner:FindFirstChild(name, true)
	if action == nil then
		return false
	end
	for _, child in action:GetChildren() do
		if child:IsA("InputBinding") and child.UIButton == button then
			return true
		end
	end
	return false
end

beforeEach(function()
	jest.resetModules()
	Input = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Input)
	owner = Instance.new("Folder")
	owner.Parent = ReplicatedStorage
	began = {}
	-- The owner is empty: the server's actions have not arrived yet.
	Lifecycle.run({ Input }, { inputOwner = owner })
	Input.ActionBegan:Connect(function(action: ClientContext.GameAction)
		table.insert(began, action)
	end)
end)

afterEach(function()
	owner:Destroy()
end)

describe("Input before the server's actions arrive", function()
	it("starts without them and makes none of its own", function()
		expect(#owner:GetChildren()).toBe(0)
	end)

	it("follows the actions once they arrive", function()
		GameActions.build().Parent = owner
		task.wait()
		local action = owner:FindFirstChild("Capture", true)
		assert(action and action:IsA("InputAction"), "expected the Capture action")
		local key = Instance.new("InputBinding")
		key.Type = Enum.InputBindingType.Scriptable
		key.Parent = action

		key:Fire(true)

		expect(Stage.waitFor(function()
			return #began > 0
		end)).toBe(true)
		expect(began).toEqual({ "Capture" })
		key:Destroy()
	end)

	it("binds a button handed over before they arrived, once they do", function()
		local button = Instance.new("TextButton")
		button.Parent = owner

		Input.bindButton("Capture", button)
		GameActions.build().Parent = owner

		expect(Stage.waitFor(function()
			return isBound("Capture", button)
		end)).toBe(true)
		button:Destroy()
	end)

	it("refuses a name that is no game action", function()
		expect(function()
			-- Reason: a caller outside the type checker could pass any name.
			Input.bindButton("Jump" :: any, Instance.new("TextButton"))
		end).toThrow('no action "Jump"')
	end)
end)
