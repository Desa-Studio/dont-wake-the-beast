--!strict
-- Tests for Window: it opens, closes and tells its owner when the player closes it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local Theme = require(UI.Theme)

local Window: typeof(require(UI.Primitives.Window))
local Motion: typeof(require(UI.Motion))
local root: ScreenGui
local closes: number

local function newWindow()
	return Window.new(root, {
		title = "Pen",
		header = "blue",
		icon = "Paw",
		onClose = function()
			closes += 1
		end,
	})
end

-- The gamepad focus cannot move outside a PlayerGui, and the tests have none: Motion reads and
-- writes it through a stand-in that starts on `start` and enters `window` on its close button.
-- Returns what holds the focus now.
local function useSelection(
	window: { read closeButton: { read instance: GuiObject } },
	start: GuiObject
): () -> GuiObject?
	local current: GuiObject? = start
	Motion.setSelection({
		get = function(): GuiObject?
			return current
		end,
		set = function(object: GuiObject?)
			current = object
		end,
		enter = function(_parent: GuiObject)
			current = window.closeButton.instance
		end,
	})
	return function(): GuiObject?
		return current
	end
end

beforeEach(function()
	jest.resetModules()
	Window = require(UI.Primitives.Window)
	Motion = require(UI.Motion)
	root = Stage.mount()
	closes = 0
end)

afterEach(function()
	root:Destroy()
end)

describe("Window", function()
	it("Window calls onClose from its close button", function()
		local window = newWindow()
		window.open()

		window.closeButton.activate()

		expect(closes).toBe(1)
	end)

	it("starts hidden, shows on open and hides once the closing animation ends", function()
		local window = newWindow()
		local function isHidden(): boolean
			return not window.instance.Visible
		end
		expect(isHidden()).toBe(true)

		window.open()
		expect(isHidden()).toBe(false)

		window.close()
		expect(Stage.waitFor(isHidden)).toBe(true)
	end)

	it("stays open when it is opened again before the closing animation ends", function()
		local window = newWindow()
		window.open()

		window.close()
		window.open()
		task.wait(0.5)

		expect(window.instance.Visible).toBe(true)
	end)
end)

describe("Window lifetime and input", function()
	it("does nothing when a retained handle opens it after destroy", function()
		local window = newWindow()

		window.destroy()

		expect(function()
			window.open()
			window.close()
		end).never.toThrow()
		expect(window.instance.Visible).toBe(false)
	end)

	it("sinks the input that lands on it, so a tap on the panel never reaches the game", function()
		local window = newWindow()

		expect(window.instance.Active).toBe(true)
	end)
end)

-- A frame of `size` px under the stage, to hold a window.
local function holder(size: Vector2): Frame
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.Parent = root
	return frame
end

describe("Window size", function()
	it("fits inside a layer smaller than its reference size", function()
		local layer = holder(Vector2.new(400, 300))

		local window = Window.new(layer, { title = "Pen", header = "blue" })
		task.wait()

		expect(window.instance.AbsoluteSize.X).toBeLessThanOrEqual(400)
		expect(window.instance.AbsoluteSize.Y).toBeLessThanOrEqual(300)
	end)

	it("takes the size it is given, and the Theme's without one, where there is room", function()
		local layer = holder(Vector2.new(3000, 2000))

		local plain = Window.new(layer, { title = "Pen", header = "blue" })
		local wide =
			Window.new(layer, { title = "Shop", header = "blue", size = Vector2.new(900, 500) })
		task.wait()

		expect(plain.instance.AbsoluteSize).toBe(Theme.Sizes.Window.Size)
		expect(wide.instance.AbsoluteSize).toBe(Vector2.new(900, 500))
	end)
end)

describe("Window and the gamepad", function()
	it("puts the buttons inside it back to rest when it closes", function()
		local window = newWindow()
		local scale = window.closeButton.instance:FindFirstChild("Scale", true)
		assert(scale and scale:IsA("UIScale"), "expected the close button to have a UIScale")
		local function read(): number
			return scale.Scale
		end
		window.open()
		window.closeButton.hover(true)
		expect(Stage.settle(read, Theme.Motion.HoverScale)).toBeCloseTo(Theme.Motion.HoverScale, 3)

		window.close()

		expect(Stage.settle(read, 1)).toBeCloseTo(1, 3)
	end)

	it("gives the gamepad focus back to where it was, if that is still on screen", function()
		local outside = Instance.new("TextButton")
		outside.Parent = root
		local window = newWindow()
		local selected = useSelection(window, outside)

		window.open()
		expect(selected()).toBe(window.closeButton.instance)
		window.close()
		expect(selected()).toBe(outside)

		window.open()
		outside:Destroy()
		window.close()
		expect(selected()).toBeNil()
	end)
end)

describe("Window parts", function()
	it("does not call onClose when its owner closes it", function()
		local window = newWindow()
		window.open()

		window.close()

		expect(closes).toBe(0)
	end)

	it("offers its body to hold the content of the screen", function()
		local window = newWindow()
		local content = Instance.new("Frame")

		content.Parent = window.body

		expect(content:IsDescendantOf(window.instance)).toBe(true)
	end)

	it("shows its title and works without icon and without onClose", function()
		local window = Window.new(root, { title = "Shop", header = "pink" })
		window.open()

		window.closeButton.activate()

		local title = window.instance:FindFirstChild("Title", true)
		assert(title and title:IsA("TextLabel"), "expected a TextLabel named Title")
		expect(title.Text).toBe("Shop")
	end)
end)
