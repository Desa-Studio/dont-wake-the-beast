--!strict
-- Tests for KeyHint: the key or the gamepad button of an action, for the device in use.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local root: ScreenGui
local parent: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	root = Stage.mount()
	parent = Instance.new("Frame")
	parent.Size = UDim2.fromOffset(179, 65)
	parent.Parent = root
end)

afterEach(function()
	root:Destroy()
	ClientHarness.destroy(harness)
end)

local function newHint(action: ClientContext.GameAction | ClientContext.InterfaceAction)
	return require(UI.Primitives.KeyHint).new(parent, ctx, action)
end

-- What the badge shows: "picture ButtonX", "text E" or "nothing".
local function shown(badge: Frame): string
	local text, picture = badge:FindFirstChild("Key", true), badge:FindFirstChild("Picture", true)
	assert(text and text:IsA("TextLabel"), "expected the text of the key")
	assert(picture and picture:IsA("ImageLabel"), "expected the picture of the button")
	if not badge.Visible then
		return "nothing"
	end
	return if picture.Visible then `picture {picture.Image}` else `text {text.Text}`
end

describe("KeyHint", function()
	it("shows the image of a gamepad button", function()
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)

		expect(shown(newHint("Capture").instance)).toBe("picture ButtonX")
	end)

	it("falls back to the text of the key", function()
		local hint = newHint("Capture")
		expect(shown(hint.instance)).toBe("text E")

		harness.hasKeyImages = false
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)

		expect(shown(hint.instance)).toBe("text X")
	end)

	it("hides on touch", function()
		local hint = newHint("Capture")

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Touch)
		expect(shown(hint.instance)).toBe("nothing")

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.KeyboardAndMouse)
		expect(shown(hint.instance)).toBe("text E")
	end)

	it("hides without a key on the device, or says another one", function()
		local alone = newHint("Pen")
		local other = require(UI.Primitives.KeyHint).new(parent, ctx, "Pen", "Menu")
		expect(shown(alone.instance)).toBe("text One")
		expect(shown(other.instance)).toBe("text One")

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)

		expect(shown(alone.instance)).toBe("nothing")
		expect(shown(other.instance)).toBe("picture DPadUp")
	end)
end)

describe("KeyHint on a button that says its key", function()
	it("does not repeat it: only another button of the gamepad shows", function()
		local label = Instance.new("TextLabel")
		label.Text = "X"
		label.Parent = parent
		local back = newHint("Back")
		expect(shown(back.instance)).toBe("nothing")
		-- Another key is no repetition.
		expect(shown(newHint("Capture").instance)).toBe("text E")

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
		expect(shown(back.instance)).toBe("picture ButtonB")
	end)
end)

describe("KeyHint as a piece", function()
	it("sits on the top left corner, wider for a long name, and takes no input", function()
		local short, long = newHint("Capture"), newHint("Sprint")
		task.wait()

		for _, hint in { short, long } do
			expect(hint.instance.AbsolutePosition.X).toBeLessThan(parent.AbsolutePosition.X)
			expect(hint.instance.AbsolutePosition.Y).toBeLessThan(parent.AbsolutePosition.Y)
			expect(hint.instance.AbsoluteSize.Y).toBe(28)
			for _, piece in hint.instance:GetDescendants() do
				expect(piece:IsA("GuiButton")).toBe(false)
			end
		end
		expect(short.instance.AbsoluteSize.X).toBe(28)
		expect(long.instance.AbsoluteSize.X).toBeGreaterThan(40)
	end)

	it("leaves nothing behind when it is destroyed", function()
		local hint = newHint("Capture")

		hint.destroy()
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)

		expect(#parent:GetChildren()).toBe(0)
	end)
end)
