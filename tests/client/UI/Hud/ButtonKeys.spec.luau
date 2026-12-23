--!strict
-- Tests for the keys on the buttons that did not show theirs well: the settings one says it has one, and
-- Shift leaves the picture of the Sprint tile in sight.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local PHONE = Vector2.new(832, 395)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.preferredInput = Enum.PreferredInput.KeyboardAndMouse
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("SettingsButton", function()
	it("shows its key", function()
		screen = require(UI.Hud.SettingsButton).build(stage, ctx)

		expect(Probe.shows(screen.instance, "Seven")).toBe(true)
	end)
end)

describe("SprintButton on a phone with a keyboard", function()
	it("shows its key clear of the picture", function()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(PHONE.X, PHONE.Y)
		layer.Parent = stage
		task.wait()
		screen = require(UI.Hud.SprintButton).build(layer, ctx)
		task.wait()
		local key = screen.instance:FindFirstChild("KeyHint", true)
		local icon = screen.instance:FindFirstChild("SprintIcon", true)
			or screen.instance:FindFirstChildWhichIsA("ImageLabel", true)
		assert(key and key:IsA("GuiObject") and key.Visible, "expected the key")
		assert(icon and icon:IsA("GuiObject"), "expected the picture")

		local over = key.AbsolutePosition.Y + key.AbsoluteSize.Y - icon.AbsolutePosition.Y
		expect(over).toBeLessThan(icon.AbsoluteSize.Y / 3)
	end)
end)
