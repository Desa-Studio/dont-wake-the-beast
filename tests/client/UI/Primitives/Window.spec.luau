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
-- writes it through a stand-in that starts on `start`. Returns what holds the focus now.
local function useSelection(start: GuiObject): () -> GuiObject?
	local current: GuiObject? = start
	Motion.setSelection({
		get = function(): GuiObject?
			return current
		end,
		set = function(object: GuiObject?)
			current = object
		end,
		usesGamepad = function(): boolean
			return true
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
		Stage.playOut(0.5) -- Time for the way out to end and hide it, which must not happen.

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

	it("gives its content nearly the whole screen of a phone, and its size back on a PC", function()
		local compact = Theme.Sizes.Window.Compact
		local layer = holder(Vector2.new(832, 395))
		local window = Window.new(layer, { title = "Pen", header = "blue", icon = "Paw" })
		task.wait()
		task.wait()
		local low = window.instance.AbsoluteSize
		local lowBody = window.body.AbsoluteSize.Y

		layer.Size = UDim2.fromOffset(1050, 620)
		task.wait()
		task.wait()

		expect(low).toBe(Vector2.new(compact.Width, 395 - 2 * compact.Margin))
		expect(lowBody).toBeGreaterThan(300)
		expect(window.closeButton.instance.AbsoluteSize.Y).toBeLessThanOrEqual(compact.Header)
		expect(window.instance.AbsoluteSize).toBe(Theme.Sizes.Window.Size)
		expect(window.body.AbsoluteSize.Y).toBeCloseTo(470 - Theme.Sizes.Window.Header, -1)
		window.destroy()
	end)

	it("takes the size it is given, and the Theme's without one, where there is room", function()
		local layer = holder(Theme.Sizes.Reference)

		local plain = Window.new(layer, { title = "Pen", header = "blue" })
		local wide =
			Window.new(layer, { title = "Shop", header = "blue", size = Vector2.new(900, 500) })
		task.wait()

		expect(plain.instance.AbsoluteSize).toBe(Theme.Sizes.Window.Size)
		expect(wide.instance.AbsoluteSize).toBe(Vector2.new(900, 500))
	end)
end)

describe("Window on a big screen", function()
	it("goes on growing where the layers stop, and follows the size of the screen", function()
		-- What Roblox leaves of 1920 x 1080 under its bar.
		local layer = holder(Vector2.new(1920, 1021))
		local window = Window.new(layer, { title = "Pen", header = "blue" })
		task.wait()

		local share = window.instance.AbsoluteSize.Y * Theme.Sizes.MaxScale / 1021
		expect(share).toBeCloseTo(Theme.Sizes.Window.Size.Y / Theme.Sizes.Reference.Y, 2)

		layer.Size = UDim2.fromOffset(1050, 620)
		task.wait()
		task.wait()
		expect(window.instance.AbsoluteSize).toBe(Theme.Sizes.Window.Size)
	end)

	it("stops growing at MaxGrowth and never shrinks", function()
		expect(Window.growthFor(Vector2.new(20000, 20000))).toBe(Theme.Sizes.Window.MaxGrowth)
		expect(Window.growthFor(Vector2.new(667, 316))).toBe(1)
		expect(Window.growthFor(Vector2.zero)).toBe(1)
	end)
end)

describe("Window body", function()
	it("lets nothing show through and is not flat", function()
		local window = newWindow()

		local back = window.instance:FindFirstChild("BodyBack", true)
		assert(back and back:IsA("Frame"), "expected the ground of the body")
		expect(back.BackgroundTransparency).toBe(0)
		expect(back:FindFirstChildOfClass("UIGradient")).toBeDefined()
		expect(back:FindFirstChild("Studs")).toBeDefined()
		-- A list in the body would lay out what is painted there as one more row.
		expect(window.body:FindFirstChildWhichIsA("GuiObject")).toBeNil()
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
		local selected = useSelection(outside)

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

-- A button named `name` inside `parent`, `y` px from its top.
local function control(parent: Instance, name: string, y: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = UDim2.fromOffset(0, y)
	button.Size = UDim2.fromOffset(80, 40)
	button.Parent = parent
	return button
end

describe("Window and the first control", function()
	it("enters on the first control that works and never on the X while there is one", function()
		local window = newWindow()
		local low, off = control(window.body, "Low", 200), control(window.body, "Off", 0)
		local high = control(window.body, "High", 100)
		off.Selectable = false
		local selected = useSelection(control(root, "Outside", 0))
		task.wait()

		window.open()
		expect(selected()).toBe(high)
		window.close()

		high.Visible = false
		window.open()
		expect(selected()).toBe(low)
	end)

	it("gives the focus back to the button that led there, whichever window hears first", function()
		for _, closesFirst in { true, false } do
			local menu, panel = newWindow(), newWindow()
			local entry = control(menu.body, "Entry", 0)
			local outside = control(root, "Outside", 0)
			local selected = useSelection(outside)
			menu.open()
			expect(selected()).toBe(entry)

			for _, isMenu in { closesFirst, not closesFirst } do
				if isMenu then
					menu.close()
				else
					panel.open()
				end
			end
			expect(selected()).toBe(panel.closeButton.instance)
			panel.close()

			expect(selected()).toBe(outside)
			menu.destroy()
			panel.destroy()
			outside:Destroy()
		end
	end)
end)

describe("Window and its X", function()
	it("does not stop on the X on the way to a control, unless it is all there is", function()
		local window = newWindow()
		local close = window.closeButton.instance
		local selected = useSelection(control(root, "Outside", 0))
		window.open()
		expect(close.Selectable).toBe(true)
		window.close()

		control(window.body, "Sell", 0)
		window.open()

		expect(close.Selectable).toBe(false)
		expect(assert(selected(), "no focus").Name).toBe("Sell")
	end)
end)

describe("Window with a list", function()
	-- A list in `window` of buttons of the game, the ones in `off` turned off.
	local function listOf(window: { read body: Frame }, off: { boolean }): { GuiButton }
		local Button = require(UI.Primitives.Button)
		local list = Instance.new("ScrollingFrame")
		list.Size = UDim2.fromScale(1, 1)
		list.Parent = window.body
		local buttons = {}
		for index, isOff in off do
			local button = Button.new(list, {
				text = "Buy",
				theme = "green",
				style = "Stud",
				onActivated = function() end,
			})
			button.instance.Position = UDim2.fromOffset(0, 80 * index)
			button.setDisabled(isOff)
			table.insert(buttons, button.instance)
		end
		task.wait()
		return buttons
	end

	it("goes past a button that is off, which would cut the list in two", function()
		local window = newWindow()
		local buttons = listOf(window, { true, false, true, false })
		local selected = useSelection(control(root, "Outside", 0))

		window.open()

		expect(selected()).toBe(buttons[2])
		for _, button in buttons do
			expect(button.Selectable).toBe(true)
		end
		-- The list itself is no stop on the way.
		local list = assert(buttons[1].Parent, "no list")
		expect((list :: any).Selectable).toBe(false)
	end)

	it("enters on the first of the list when all of them are off", function()
		local window = newWindow()
		local buttons = listOf(window, { true, true })
		local selected = useSelection(control(root, "Outside", 0))

		window.open()

		expect(selected()).toBe(buttons[1])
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
