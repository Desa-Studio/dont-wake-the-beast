--!strict
-- Tests for the focus when a panel closes: it goes back to the button that opened it only for a player who
-- still moves with the keyboard or the gamepad. A mouse or a finger wants no ring on a button.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local jest = JestGlobals.jest

local GAMEPAD = Enum.PreferredInput.Gamepad
local KEYBOARD = Enum.PreferredInput.KeyboardAndMouse

-- Each test mounts the whole interface, which on a busy PC takes seconds.
local function it(name: string, run: () -> ())
	JestGlobals.it(name, run, 60000)
end

local harness: ClientHarness.Harness
local device: Device.Device
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
end)

afterEach(function()
	device.destroy()
end)

local function frames(count: number)
	for _ = 1, count do
		task.wait()
		ClientHarness.advance(harness, 1 / 60)
	end
end

-- Opens Upgrades from its button, which has the focus, and leaves the focus inside the panel.
local function openFromMenu(input: Enum.PreferredInput)
	device = Device.mount(harness, Device.Screens.Desktop)
	ClientHarness.setPreferredInput(harness, input)
	ClientHarness.press(harness, "Menu")
	frames(2)
	harness.selected = device.area:FindFirstChild("UpgradesButton", true) :: GuiObject
	frames(1)
	Probe.handlers(watch, device.area, "UpgradesButton").activate(Enum.UserInputType.Keyboard)
	frames(2)
	local selected = assert(harness.selected, "no focus in the panel")
	expect(selected:FindFirstAncestor("UpgradesPanel")).never.toBeNil()
end

local function close()
	device.ctx.PanelControls.close()
	frames(2)
	expect(device.ctx.PanelControls.current()).toBeNil()
end

describe("The focus when a panel closes", function()
	for _, input in { KEYBOARD, GAMEPAD } do
		it(`goes back to its button: {input.Name}`, function()
			openFromMenu(input)

			close()

			local selected = harness.selected
			expect(selected and selected.Name).toBe("UpgradesButton")
		end)

		it(`stays away from a mouse or a finger: {input.Name}`, function()
			openFromMenu(input)

			ClientHarness.use(harness, "Pointer")
			close()

			expect(harness.selected).toBeNil()
		end)
	end
end)
