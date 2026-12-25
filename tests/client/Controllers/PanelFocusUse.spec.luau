--!strict
-- Tests for the focus in the panels a player acts in with a gamepad: it enters Settings and Index, goes to
-- each of their own controls, presses them and leaves (decision D103).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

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

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

-- Each test mounts the whole interface, which on a busy PC takes seconds.
local function it(name: string, run: () -> ())
	JestGlobals.it(name, run, 60000)
end

local harness: ClientHarness.Harness
local device: Device.Device
local ctx: ClientContext.ClientContext
local watch: Probe.Watch

local function frames(count: number)
	for _ = 1, count do
		task.wait()
		ClientHarness.advance(harness, 1 / 60)
	end
end

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	device = Device.mount(harness, Device.Screens.Desktop)
	ctx = device.ctx
	ClientHarness.setPreferredInput(harness, Enum.PreferredInput.Gamepad)
	harness.ownPosition = Steps.home
end)

afterEach(function()
	device.destroy()
end)

-- The collection with the four species of Meadow, whose reward is `claimed` or waits.
local function pushMeadow(claimed: boolean)
	local obtained = {}
	for _, rarity in { "common", "uncommon", "rare", "epic" } do
		obtained[`meadow_{rarity}`] = { Normal = true }
	end
	local collection = { obtained = obtained, claimed = if claimed then { Meadow = true } else {} }
	Steps.push(harness, { collection = collection })
	frames(20)
end

-- Opens the panel of the button `name` of the HUD with `A`.
local function enterFrom(name: string)
	-- MorePanel has buttons of the same names, which do not show here.
	local hud = assert(device.area:FindFirstChild("Hud"), "no HUD")
	harness.selected = hud:FindFirstChild(name, true) :: GuiObject
	frames(1)
	Probe.handlers(watch, hud, name).activate(Enum.UserInputType.Gamepad1)
	-- The focus settles once the engine has placed what the panel draws.
	frames(20)
end

-- The name of what has the focus inside `panel`; "outside" when it is not in there.
local function focusIn(panel: string): string
	local selected = harness.selected
	return if selected and selected:FindFirstAncestor(panel) then selected.Name else "outside"
end

-- Moves the focus to the control `name` of `panel`, as the engine does, which only goes to what can take
-- it, and presses it with `A` if `isPressed`.
local function moveTo(panel: string, name: string, isPressed: boolean)
	local root = assert(device.area:FindFirstChild(panel, true), `no {panel}`)
	local control = root:FindFirstChild(name, true)
	assert(control and control:IsA("GuiButton"), `no {name} in {panel}`)
	expect(`{name} {control.Selectable}`).toBe(`{name} true`)
	expect(require(UI.Motion).isShown(control)).toBe(true)
	harness.selected = control
	frames(20)
	-- Nothing takes it from there while the player looks.
	expect(focusIn(panel)).toBe(name)
	if isPressed then
		Probe.handlers(watch, root, name).activate(Enum.UserInputType.Gamepad1)
		frames(2)
	end
end

local function leave()
	ClientHarness.press(harness, "Back")
	frames(2)
	expect(ctx.PanelControls.current()).toBeNil()
end

describe("Settings with a gamepad", function()
	it("enters, goes to each control, changes it and leaves", function()
		local saved = { sound = true, music = true, effects = "Auto", pajamas = true }
		Steps.push(harness, { settings = saved })
		enterFrom("MoreButton")
		moveTo("MorePanel", "OpenSettings", true)
		expect(focusIn("SettingsPanel")).toBe("SoundSwitch")

		moveTo("SettingsPanel", "MusicSwitch", true)
		moveTo("SettingsPanel", "AutoButton", false)
		moveTo("SettingsPanel", "HighButton", false)
		moveTo("SettingsPanel", "LowButton", true)
		moveTo("SettingsPanel", "SoundSwitch", true)

		expect(ctx.SettingsControls.get()).toEqual({
			sound = false,
			music = false,
			effects = "Low",
			pajamas = true,
		})
		-- What it pressed keeps the focus.
		expect(focusIn("SettingsPanel")).toBe("SoundSwitch")
		leave()
		local selected = harness.selected
		expect(selected and selected.Name).toBe("MoreButton")
	end)
end)

describe("Index with a gamepad", function()
	it("enters, goes to each tab and to a beast, and leaves", function()
		pushMeadow(false)
		enterFrom("IndexButton")
		expect(focusIn("CollectionPanel")).never.toBe("outside")
		expect(focusIn("CollectionPanel")).never.toBe("Close")

		for _, tab in { "SwampTab", "CanyonTab", "LegendaryTab", "MeadowTab" } do
			moveTo("CollectionPanel", tab, true)
			expect(focusIn("CollectionPanel")).toBe(tab)
		end
		moveTo("CollectionPanel", "meadow_commonCard", false)

		leave()
		local selected = harness.selected
		expect(selected and selected.Name).toBe("IndexButton")
	end)

	it("collects a reward and is not left without a control", function()
		pushMeadow(false)
		enterFrom("IndexButton")

		moveTo("CollectionPanel", "RewardButton", true)
		expect(ctx.CollectionControls.claiming()).toBe("Meadow")
		pushMeadow(true)

		expect(ctx.CollectionControls.claiming()).toBeNil()
		-- The button is gone: the focus is on another control of the panel, never on its X.
		expect(focusIn("CollectionPanel")).never.toBe("outside")
		expect(focusIn("CollectionPanel")).never.toBe("RewardButton")
		expect(focusIn("CollectionPanel")).never.toBe("Close")
		leave()
	end)
end)
