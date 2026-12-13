--!strict
-- Tests for Button: what an activation and a press do. A test in Run mode has no input, so it
-- drives the button through the functions its engine events are wired to.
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

local Button: typeof(require(UI.Primitives.Button))
local root: ScreenGui
local activations: number

local function newButton(theme: string)
	return Button.new(root, {
		text = "Play",
		theme = theme,
		style = "Stud",
		onActivated = function()
			activations += 1
		end,
	})
end

-- The scale the button grows and shrinks with: what the player sees of a hover and of a press.
local function scaleOf(instance: Instance): UIScale
	local scale = instance:FindFirstChild("Scale", true)
	assert(scale and scale:IsA("UIScale"), "expected the button to have a UIScale named Scale")
	return scale
end

local function textOf(instance: Instance, name: string): TextLabel
	local label = instance:FindFirstChild(name, true)
	assert(label and label:IsA("TextLabel"), `expected a TextLabel named {name}`)
	return label
end

beforeEach(function()
	-- Motion keeps the instances it animates in the module, so every test loads fresh copies.
	jest.resetModules()
	Button = require(UI.Primitives.Button)
	root = Stage.mount()
	activations = 0
end)

afterEach(function()
	root:Destroy()
end)

describe("Button activation", function()
	it("Button calls onActivated once per activation and not while disabled", function()
		local button = newButton("green")

		button.activate()
		expect(activations).toBe(1)

		button.setDisabled(true)
		button.activate()
		expect(activations).toBe(1)

		button.setDisabled(false)
		button.activate()
		expect(activations).toBe(2)
	end)

	it("takes a disabled button out of the reach of touch and gamepad", function()
		local button = newButton("green")

		button.setDisabled(true)

		expect(button.instance.Active).toBe(false)
		expect(button.instance.Selectable).toBe(false)
	end)

	it("refuses a theme the Theme does not have", function()
		expect(function()
			newButton("no-such-theme")
		end).toThrow("unknown theme")
	end)
end)

describe("Button states", function()
	it("Button shows its pressed state while held and returns to rest", function()
		local button = newButton("blue")
		local scale = scaleOf(button.instance)
		local function read(): number
			return scale.Scale
		end

		button.press()
		expect(Stage.settle(read, Theme.Motion.PressScale)).toBeCloseTo(Theme.Motion.PressScale, 3)

		button.release()
		expect(Stage.settle(read, 1)).toBeCloseTo(1, 3)
	end)

	it("grows under the pointer and goes back when it leaves", function()
		local button = newButton("blue")
		local scale = scaleOf(button.instance)
		local function read(): number
			return scale.Scale
		end

		button.hover(true)
		expect(Stage.settle(read, Theme.Motion.HoverScale)).toBeCloseTo(Theme.Motion.HoverScale, 3)

		button.hover(false)
		expect(Stage.settle(read, 1)).toBeCloseTo(1, 3)
	end)

	it("does not react to a press while disabled", function()
		local button = newButton("blue")
		local scale = scaleOf(button.instance)

		button.setDisabled(true)
		button.press()
		task.wait(Theme.Motion.Press.Time * 2)

		expect(scale.Scale).toBe(1)
	end)
end)

describe("Button updates", function()
	it("changes its text on the label and on its offset copy without rebuilding", function()
		local button = newButton("green")
		local before = #button.instance:GetDescendants()

		button.setText("Claim")

		expect(textOf(button.instance, "Text").Text).toBe("Claim")
		expect(textOf(button.instance, "TextShadow").Text).toBe("Claim")
		expect(#button.instance:GetDescendants()).toBe(before)
	end)

	it("recolors every tinted layer when the theme changes, without rebuilding", function()
		local button = newButton("green")
		local before = #button.instance:GetDescendants()
		local red = Theme.ButtonThemes.red

		button.setTheme("red")

		local shadow = textOf(button.instance, "TextShadow")
		local body = button.instance:FindFirstChild("Body")
		assert(body and body:IsA("Frame"), "expected a Frame named Body")
		expect(body.BackgroundColor3).toBe(red.Outline)
		expect(shadow.TextColor3).toBe(red.Text)
		expect(#button.instance:GetDescendants()).toBe(before)
	end)
end)
