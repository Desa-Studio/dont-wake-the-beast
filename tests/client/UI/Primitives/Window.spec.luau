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

local Window: typeof(require(UI.Primitives.Window))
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

beforeEach(function()
	jest.resetModules()
	Window = require(UI.Primitives.Window)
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
