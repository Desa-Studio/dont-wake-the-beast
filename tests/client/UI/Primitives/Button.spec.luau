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
end)

describe("Button and its click", function()
	it("tells Audio of a click, but not of a disabled button nor a silent one", function()
		local taps = 0
		require(UI.Motion).Tapped:Connect(function()
			taps += 1
		end)
		local button = newButton("green")
		-- One that is held down: letting go of it is no click.
		local held = Button.new(root, {
			text = "Hold",
			theme = "green",
			style = "Stud",
			silent = true,
			onActivated = function()
				activations += 1
			end,
		})

		button.activate()
		expect(taps).toBe(1)
		button.setDisabled(true)
		button.activate()
		expect(taps).toBe(1)
		held.activate(Enum.UserInputType.Touch)
		expect(taps).toBe(1)
		expect(activations).toBe(2)
	end)

	it("takes a disabled button out of the gamepad's reach but keeps it sinking input", function()
		local button = newButton("green")

		button.setDisabled(true)

		-- A tap on a disabled button must not fall through to the game under it.
		expect(button.instance.Active).toBe(true)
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
end)

describe("Button input", function()
	it("bounces on a gamepad activation and not again on a pointer one", function()
		local button = newButton("blue")
		local scale = scaleOf(button.instance)

		-- A click or a tap already pressed and released the button: no second bounce.
		button.activate(Enum.UserInputType.MouseButton1)
		expect(scale.Scale).toBe(1)
		button.activate(Enum.UserInputType.Touch)
		expect(scale.Scale).toBe(1)

		button.activate(Enum.UserInputType.Gamepad1)
		expect(scale.Scale).toBeCloseTo(Theme.Motion.PressScale, 3)
	end)

	it("does not react to a press while disabled", function()
		local button = newButton("blue")
		local scale = scaleOf(button.instance)

		button.setDisabled(true)
		button.press()
		-- Time for it to sink, which must not happen.
		Stage.playOut(Theme.Motion.Press.Time * 2)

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

describe("Button disabled again", function()
	it("leaves its motion alone when told again that it is disabled", function()
		local button = newButton("green")
		local scale = scaleOf(button.instance)
		button.setDisabled(true)
		Stage.playOut(Theme.Motion.Release.Time * 2)
		local writes = 0
		local connection = scale:GetPropertyChangedSignal("Scale"):Connect(function()
			writes += 1
		end)

		-- Off its rest on purpose: only a rest tween played again would bring it back.
		scale.Scale = 0.9
		button.setDisabled(true)
		Stage.playOut(Theme.Motion.Release.Time * 2)
		connection:Disconnect()

		expect(scale.Scale).toBeCloseTo(0.9, 3)
		expect(writes).toBeLessThanOrEqual(1)
	end)

	it("gives its label the rest colour back when enabled again under another theme", function()
		local button = newButton("green")
		local front = textOf(button.instance, "Text")
		local rest = front.TextColor3

		button.setDisabled(true)
		button.setTheme("red")
		button.setDisabled(false)

		expect(front.TextColor3).toBe(rest)
		expect(textOf(button.instance, "TextShadow").TextColor3).toBe(Theme.ButtonThemes.red.Text)
	end)
end)

describe("Button as a tile", function()
	it(
		"folds to a tile with its icon over its label and unfolds to the size of its style",
		function()
			local button = Button.new(root, {
				text = "Play",
				theme = "green",
				style = "Stud",
				icon = "Paw",
				onActivated = function() end,
			})
			local icon = button.instance:FindFirstChild("Icon", true)
			local box = button.instance:FindFirstChild("TextBox", true)
			assert(
				icon and icon:IsA("Frame") and box and box:IsA("Frame"),
				"expected icon and label"
			)
			local tile, style = Theme.Sizes.ButtonTile.Size, Theme.Sizes.Buttons.Stud.Size

			button.setTile(true)
			local folded = button.instance.Size
			local iconOver = icon.Position.X.Scale == 0.5 and box.Position.Y.Scale == 1
			button.setTile(false)

			expect(folded).toEqual(UDim2.fromOffset(tile.X, tile.Y))
			expect(iconOver).toBe(true)
			expect(button.instance.Size).toEqual(UDim2.fromOffset(style.X, style.Y))
			expect(icon.Position.X.Scale).toBe(0)
		end
	)
end)

describe("Button icon", function()
	it("changes its icon, and its label takes the place of one that goes", function()
		local button = Button.new(root, {
			text = "400",
			theme = "cash",
			style = "Glossy",
			icon = "Coin",
			onActivated = function() end,
		})
		local box = button.instance:FindFirstChild("TextBox", true)
		assert(box and box:IsA("Frame"), "expected the label")
		local function icons(): number
			local count = 0
			for _, piece in button.instance:GetDescendants() do
				count += if piece.Name == "Icon" then 1 else 0
			end
			return count
		end
		local beside = box.Position.X.Offset

		button.setIcon("Lock")
		expect(icons()).toBe(1)
		expect(box.Position.X.Offset).toBe(beside)

		button.setIcon(nil)
		expect(icons()).toBe(0)
		expect(box.Position.X.Offset).toBeLessThan(beside)

		button.setIcon("Coin")
		expect(icons()).toBe(1)
		expect(box.Position.X.Offset).toBe(beside)
	end)
end)
