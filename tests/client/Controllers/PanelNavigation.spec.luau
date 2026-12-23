--!strict
-- Tests for the interface without a finger: the real App on a PC and on a phone, with a keyboard and with
-- a gamepad. The focus goes in, stays in and comes back out, so nobody is ever locked in (decision D103).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local jest = JestGlobals.jest

type PanelName = ClientContext.PanelName

local GAMEPAD = Enum.PreferredInput.Gamepad
local KEYBOARD = Enum.PreferredInput.KeyboardAndMouse
local PANELS: { PanelName } =
	{ "Pen", "Upgrades", "FullPen", "Rebirth", "Biomes", "Shop", "Index", "Settings", "More" }
-- The panels with a number, in its order.
local NUMBERED: { PanelName } =
	{ "Pen", "Upgrades", "Rebirth", "Biomes", "Shop", "Index", "Settings" }

-- Each test mounts the whole interface, which on a busy PC takes seconds.
local function it(name: string, run: () -> ())
	JestGlobals.it(name, run, 60000)
end

local harness: ClientHarness.Harness
local device: Device.Device
local ctx: ClientContext.ClientContext
local watch: Probe.Watch

-- Mounts the game on `screen`, for a player who uses `input`, home with coins and beasts.
local function mount(screen: string, input: Enum.PreferredInput)
	device = Device.mount(harness, Device.Screens[screen])
	ctx = device.ctx
	ClientHarness.setPreferredInput(harness, input)
	harness.ownPosition = Steps.home
	Steps.push(harness, Steps.trip(0, { coins = 3200000, pen = Steps.pen(6), penCapacity = 10 }))
	ClientHarness.advance(harness, 0.3)
end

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

local function press(action: ClientContext.InterfaceAction)
	ClientHarness.press(harness, action)
	frames(2)
end

-- Presses the button `name` as `A` does on the piece that has the focus.
local function activate(name: string)
	harness.selected = device.area:FindFirstChild(name, true) :: GuiObject
	frames(1)
	Probe.handlers(watch, device.area, name).activate(Enum.UserInputType.Gamepad1)
	frames(2)
end

-- The name of what has the focus and of the panel it is in, "Pen Close"; "nothing" without focus.
local function focus(): string
	local selected = harness.selected
	local window = selected and selected:FindFirstAncestor("Window")
	local screen = window and window.Parent
	return if selected then `{if screen then screen.Name else "Hud"} {selected.Name}` else "nothing"
end

local function beastWaits()
	Steps.push(harness, { fullPen = { species = "meadow_uncommon" } })
	frames(2)
end

describe("Back", function()
	for _, input in { KEYBOARD, GAMEPAD } do
		it(`closes the panel with Back: {input.Name}`, function()
			mount("Desktop", input)
			for _, panel in PANELS do
				ctx.PanelControls.open(panel)
				frames(2)
				expect(ctx.PanelControls.current()).toBe(panel)

				press("Back")

				expect(`{panel} {ctx.PanelControls.current()}`).toBe(`{panel} nil`)
			end
		end)
	end

	it("does nothing with Back in the game", function()
		mount("Desktop", GAMEPAD)
		local began = 0
		ctx.Input.InterfaceBegan:Connect(function()
			began += 1
		end)

		press("Back")

		expect(began).toBe(0)
		expect(ctx.PanelControls.current()).toBeNil()
	end)

	it("enters and leaves the menu with the key of the menu on a keyboard", function()
		mount("Desktop", KEYBOARD)

		press("Menu")
		expect(focus()).toBe("Hud PenButton")
		press("Menu")

		expect(focus()).toBe("nothing")
	end)

	it("lets go of the menu, which gives the jump back", function()
		mount("Desktop", GAMEPAD)
		press("Menu")
		expect(focus()).toBe("Hud PenButton")

		press("Back")

		expect(focus()).toBe("nothing")
	end)
end)

describe("The numbers", function()
	it("opens and closes each panel with its number", function()
		mount("Desktop", KEYBOARD)
		for _, panel in NUMBERED do
			press(panel)
			expect(ctx.PanelControls.current()).toBe(panel)

			press(panel)
			expect(ctx.PanelControls.current()).toBeNil()
		end
		press("Shop")
		press("Index")
		expect(ctx.PanelControls.current()).toBe("Index")
	end)

	it("closes the full pen prompt with the number of the pen", function()
		mount("Desktop", KEYBOARD)
		beastWaits()
		expect(ctx.PanelControls.current()).toBe("FullPen")

		press("Pen")

		expect(ctx.PanelControls.current()).toBeNil()
	end)

	it("opens Settings by its number with the menu folded", function()
		mount("Phone", KEYBOARD)
		expect(Device.isShown(device, "OpenSettings")).toBe(false)

		press("Settings")

		expect(ctx.PanelControls.current()).toBe("Settings")
	end)
end)

describe("The numbers and the focus", function()
	it("puts the focus in the panel for the arrows, and takes it out with the mouse", function()
		mount("Desktop", KEYBOARD)

		-- While it loads there is only the X; the focus goes on to the first button once there is one.
		press("Upgrades")
		expect(focus()).toBe("UpgradesPanel Close")
		Steps.push(harness, { upgrades = ctx.EconomyControls.upgrades() })
		frames(20)
		expect(focus()).toBe("UpgradesPanel BuyButton")

		ClientHarness.use(harness, "Pointer")
		frames(2)
		expect(focus()).toBe("nothing")
		expect(ctx.PanelControls.current()).toBe("Upgrades")
	end)

	it("leaves the focus alone when a mouse opens the panel", function()
		mount("Desktop", KEYBOARD)

		Probe.handlers(watch, device.area, "UpgradesButton")
			.activate(Enum.UserInputType.MouseButton1)
		frames(2)

		expect(ctx.PanelControls.current()).toBe("Upgrades")
		expect(focus()).toBe("nothing")
	end)
end)

describe("The focus of the gamepad", function()
	it("puts the focus inside a panel the server opens", function()
		mount("Desktop", GAMEPAD)
		expect(focus()).toBe("nothing")

		beastWaits()

		expect(ctx.PanelControls.current()).toBe("FullPen")
		expect(focus()).toMatch("^FullPenPrompt ")
		expect(focus()).never.toBe("FullPenPrompt Close")
	end)

	it("gives the jump back after closing", function()
		mount("Desktop", GAMEPAD)
		beastWaits()

		press("Back")

		expect(ctx.PanelControls.current()).toBeNil()
		expect(focus()).toBe("nothing")
	end)
end)

describe("The way back of the focus", function()
	it("goes back to the button that opened it", function()
		mount("Desktop", GAMEPAD)
		activate("UpgradesButton")
		expect(focus()).toMatch("^UpgradesPanel ")

		press("Back")

		expect(focus()).toBe("Hud UpgradesButton")
	end)

	it("goes back to More from a panel opened inside it", function()
		mount("Phone", GAMEPAD)
		activate("MoreButton")
		expect(focus()).toBe("MorePanel OpenBiomes")
		activate("OpenIndex")
		expect(ctx.PanelControls.current()).toBe("Index")
		expect(focus()).toMatch("^CollectionPanel ")

		press("Back")

		expect(ctx.PanelControls.current()).toBeNil()
		expect(focus()).toBe("Hud MoreButton")
	end)

	it("enters the menu with DPadUp", function()
		mount("Phone", GAMEPAD)

		press("Menu")

		expect(focus()).toBe("Hud PenButton")
		-- With a panel open the pad moves inside it.
		ctx.PanelControls.open("Shop")
		frames(2)
		press("Menu")
		expect(focus()).toMatch("^ShopPanel ")
	end)
end)

describe("The focus that would get lost", function()
	it("keeps the focus inside the open panel", function()
		mount("Desktop", GAMEPAD)
		ctx.PanelControls.open("Pen")
		frames(2)
		expect(focus()).toMatch("^PenPanel ")

		-- The card of a beast that was sold is gone.
		harness.selected = nil
		frames(2)
		expect(focus()).toMatch("^PenPanel ")

		harness.selected = device.area:FindFirstChild("PenButton", true) :: GuiObject
		frames(2)
		expect(focus()).toMatch("^PenPanel ")
	end)

	it("lets the focus go on a touch", function()
		mount("Desktop", GAMEPAD)
		ctx.PanelControls.open("Pen")
		frames(2)

		ClientHarness.use(harness, "Pointer")
		frames(3)
		expect(focus()).toBe("nothing")

		-- A tablet with a gamepad says Gamepad all along: the next press of the gamepad brings it back.
		ClientHarness.use(harness, "Gamepad")
		frames(2)
		expect(focus()).toMatch("^PenPanel ")
	end)
end)

describe("The focus that comes back", function()
	it("puts it back when the player returns to the gamepad", function()
		mount("Desktop", GAMEPAD)
		ctx.PanelControls.open("Pen")
		frames(2)

		ClientHarness.setPreferredInput(harness, KEYBOARD)
		frames(2)
		expect(focus()).toBe("nothing")
		ClientHarness.setPreferredInput(harness, GAMEPAD)
		frames(2)

		expect(focus()).toMatch("^PenPanel ")
	end)

	it("moves and leaves in a panel that is still empty, with buttons of its own", function()
		mount("Desktop", GAMEPAD)
		local window = device.area:FindFirstChild("SettingsPanel", true)
		local glass = assert(window and window:FindFirstChild("Glass", true), "expected the glass")
		for index = 1, 2 do
			local button = Instance.new("TextButton")
			button.Name = `Try{index}`
			button.Position = UDim2.fromOffset(20, 4 + 80 * (2 - index))
			button.Size = UDim2.fromOffset(100, 60)
			button.Parent = glass
		end

		ctx.PanelControls.open("Settings")
		frames(3)
		-- The one at the top, whichever was made first.
		expect(focus()).toBe("SettingsPanel Try2")
		harness.selected = glass:FindFirstChild("Try1") :: GuiObject
		frames(2)
		expect(focus()).toBe("SettingsPanel Try1")
		press("Back")

		expect(focus()).toBe("nothing")
	end)
end)

-- What the badge on the button `name` shows now, or nil without one that shows.
local function hintOn(name: string): string?
	local hud = assert(device.area:FindFirstChild("Hud"), "no HUD")
	local button = assert(hud:FindFirstChild(name, true), `no {name}`)
	for _, badge in button:GetDescendants() do
		if badge.Name == "KeyHint" and badge:IsA("GuiObject") and badge.Visible then
			-- Reason: KeyHint makes the two with these classes.
			local picture = badge:FindFirstChild("Picture", true) :: ImageLabel
			if picture.Visible then
				return picture.Image
			end
			return (badge:FindFirstChild("Key", true) :: TextLabel).Text
		end
	end
	return nil
end

describe("The hints of the interface", function()
	it("shows on each button the key of the device, and none to a finger", function()
		mount("Desktop", KEYBOARD)
		local keys: { [string]: string } = {
			PenButton = "One",
			UpgradesButton = "Two",
			RebirthButton = "Three",
			BiomesButton = "Four",
			OpenShop = "Five",
			IndexButton = "Six",
			CalmButton = "Q",
			SprintButton = "Shift",
			CaptureButton = "E",
			CartButton = "BackSlash",
		}
		for name, key in keys do
			expect(`{name} {hintOn(name)}`).toBe(`{name} {key}`)
		end

		ClientHarness.setPreferredInput(harness, GAMEPAD)
		expect(hintOn("PenButton")).toBe("DPadUp")
		expect(hintOn("UpgradesButton")).toBeNil()
		expect(hintOn("CalmButton")).toBe("ButtonY")
		expect(hintOn("CartButton")).toBe("DPadUp")

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Touch)
		for name in keys do
			expect(`{name} {hintOn(name)}`).toBe(`{name} nil`)
		end
	end)

	it("shows how to go back on the X of every panel", function()
		mount("Desktop", GAMEPAD)
		local count = 0
		for _, button in device.area:GetDescendants() do
			if button.Name == "Close" and button:FindFirstAncestor("Window") then
				count += 1
				expect((button:FindFirstChild("KeyHint", true) :: GuiObject).Visible).toBe(true)
			end
		end
		expect(count).toBeGreaterThanOrEqual(#PANELS)
	end)
end)
