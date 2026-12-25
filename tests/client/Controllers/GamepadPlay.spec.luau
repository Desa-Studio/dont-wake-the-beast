--!strict
-- Tests for who plays with a gamepad from the first minute (R012-AV): the stick always walks, the menu says
-- its button in the tutorial too, and what has the focus is seen on a button of any color.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Device = require(ReplicatedStorage.Tests.client.Device)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local jest = JestGlobals.jest

local Theme = require(StarterPlayer.StarterPlayerScripts.Client.UI.Theme)

-- Each test mounts the whole interface, which on a busy PC takes seconds.
local function it(name: string, run: () -> ())
	JestGlobals.it(name, run, 60000)
end

local harness: ClientHarness.Harness
local device: Device.Device

local function frames(count: number)
	for _ = 1, count do
		task.wait()
		ClientHarness.advance(harness, 1 / 60)
	end
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	device = Device.mount(harness, Device.Screens.Desktop)
	ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
	harness.ownPosition = Steps.home
	Steps.push(harness, { plot = 1, coins = 100 })
	frames(2)
end)

afterEach(function()
	device.destroy()
end)

-- How many badges with a key show on the button `name`.
local function badgesOn(name: string): number
	local button = assert(device.area:FindFirstChild(name, true), `no {name}`)
	local shown = 0
	for _, badge in button:GetDescendants() do
		if badge.Name == "KeyHint" and badge:IsA("GuiObject") and badge.Visible then
			shown += 1
		end
	end
	return shown
end

describe("The stick of the gamepad", function()
	it("walks: it lets go of a button of the HUD, which keeps the character still", function()
		ClientHarness.press(harness, "Menu")
		frames(2)
		expect(harness.selected).toBeDefined()

		-- The pad goes on through the buttons.
		ClientHarness.use(harness, "Gamepad")
		frames(2)
		expect(harness.selected).toBeDefined()

		ClientHarness.use(harness, "Stick")
		frames(2)
		expect(harness.selected).toBeNil()
	end)

	it("moves inside a window, which keeps the focus", function()
		device.ctx.PanelControls.open("Shop")
		frames(10)
		local panel = assert(device.area:FindFirstChild("ShopPanel", true), "no shop")
		local row = assert(panel:FindFirstChild("AutoCollectRow", true), "no row")
		local further = row:FindFirstChildWhichIsA("GuiButton", true)
		harness.selected = further

		-- Looked at before the next frame, in which the window would take the focus back to its first button.
		ClientHarness.use(harness, "Stick")

		expect(further).toBeDefined()
		expect(harness.selected).toBe(further)
	end)
end)

describe("The badge that says how to enter the menu", function()
	it("goes on the menu while it is the only button, and else on the first one", function()
		expect(badgesOn("OpenShop")).toBe(1)
		expect(badgesOn("MoreButton")).toBe(0)

		Steps.push(harness, { tutorial = { step = 1, goal = "capture" } })
		frames(2)
		expect(badgesOn("MoreButton")).toBe(1)

		-- A finger needs none, and on a keyboard the menu has never had one.
		for _, input in { Enum.PreferredInput.Touch, Enum.PreferredInput.KeyboardAndMouse } do
			ClientHarness.setPreferredInput(harness, input)
			expect(badgesOn("MoreButton")).toBe(0)
		end

		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
		expect(badgesOn("MoreButton")).toBe(1)
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		frames(2)
		expect(badgesOn("MoreButton")).toBe(0)
		expect(badgesOn("OpenShop")).toBe(1)
	end)
end)

-- Has a beast wake up, with a Second Chance on offer that Roblox may be asking for already.
local function wake(requested: boolean)
	local now = harness.clock:now()
	local window = { openedAt = now, endsAt = now + 10, requested = requested }
	Steps.push(harness, Steps.trip(1, { escape = window }))
	-- Longer than the offer ignores presses once it came up.
	ClientHarness.advance(harness, 0.5)
	frames(2)
end

-- How many times the player let the beast go.
local function declines(): number
	local count = 0
	for _, name in ClientHarness.sentNames(harness) do
		count += if name == "SecondChanceDecline" then 1 else 0
	end
	return count
end

describe("The offer to save a beast, without a finger", function()
	it("closes with Back, which its X says", function()
		wake(false)
		expect(badgesOn("NoThanks")).toBe(1)

		ClientHarness.press(harness, "Back")
		frames(2)

		expect(declines()).toBe(1)
	end)

	it("stays when Back closes what is over it: a second press is for the offer", function()
		wake(false)
		device.ctx.PanelControls.open("Settings")
		frames(3)

		ClientHarness.press(harness, "Back")
		frames(2)
		expect(device.ctx.PanelControls.current()).toBeNil()
		expect(declines()).toBe(0)

		ClientHarness.press(harness, "Back")
		frames(2)
		expect(declines()).toBe(1)
	end)

	it("leaves Back alone while Roblox asks for it, and once it is gone", function()
		wake(true)
		local back = harness.interfaceOwner:FindFirstChild("BackActions") :: InputContext
		expect(back.Enabled).toBe(false)

		Steps.push(harness, { escape = { openedAt = 1, endsAt = 1, requested = false } })
		ClientHarness.advance(harness, 0.5)
		frames(2)
		expect(back.Enabled).toBe(true)
		ClientHarness.press(harness, "Back")
		frames(2)
		expect(back.Enabled).toBe(false)
	end)
end)

describe("The ring of the focus", function()
	it("is white over a dark one that sticks out, to be seen on any color", function()
		local button = device.area:FindFirstChild("MoreButton", true) :: GuiButton
		local ring = assert(button.SelectionImageObject, "no ring")
		local light, dark = nil, nil
		-- Of a selection image the engine draws the frame and its lines, and none of the frames in it.
		for _, piece in ring:GetChildren() do
			if piece:IsA("UIStroke") then
				if piece.Color == Theme.Colors.White then
					light = piece
				elseif piece.Color == Theme.Colors.StrokeDark then
					dark = piece
				end
			end
		end
		assert(light and dark, "expected a white line and a dark one")
		-- Seen from a sofa: four times the outline a button has anyway.
		expect(light.Thickness).toBeGreaterThanOrEqual(4)
		expect(dark.Thickness).toBeGreaterThan(light.Thickness)
		expect(light.ZIndex).toBeGreaterThan(dark.ZIndex)
	end)
end)
