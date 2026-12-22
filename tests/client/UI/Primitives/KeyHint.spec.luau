--!strict
-- Tests for KeyHint: the key or the gamepad button of an action, for the device in use.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Input = require(ReplicatedStorage.Shared.Config.Input)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local KeyHint = require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.KeyHint)
local BINDING = Input.SaveBeast

local root: ScreenGui

beforeEach(function()
	root = Stage.mount()
end)

afterEach(function()
	root:Destroy()
end)

describe("KeyHint", function()
	it("shows the picture of a gamepad button, or its name without one", function()
		local view = KeyHint.viewOf(Enum.PreferredInput.Gamepad, BINDING)

		assert(view, "expected a hint for a gamepad")
		local image = UserInputService:GetImageForKeyCode(BINDING.Gamepad)
		expect(view.image).toBe(image)
		expect(view.text).never.toBe("")
	end)

	it("shows the letter of the key", function()
		local view = KeyHint.viewOf(Enum.PreferredInput.KeyboardAndMouse, BINDING)

		expect(view).toEqual({
			image = "",
			text = UserInputService:GetStringForKeyCode(BINDING.Keyboard),
		})
	end)

	it("says nothing to a finger", function()
		expect(KeyHint.viewOf(Enum.PreferredInput.Touch, BINDING)).toBeNil()
	end)

	it("draws the hint of the device in use and takes no input", function()
		local hint = KeyHint.new(root, BINDING)
		local view = KeyHint.viewOf(UserInputService.PreferredInput, BINDING)

		expect(hint.instance.Visible).toBe(view ~= nil)
		for _, piece in hint.instance:GetDescendants() do
			expect(piece:IsA("GuiButton")).toBe(false)
		end
		hint.destroy()
		expect(#root:GetChildren()).toBe(0)
	end)
end)
