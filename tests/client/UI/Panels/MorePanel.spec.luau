--!strict
-- Tests for MorePanel: the menu of the phone opens the panels that are not of every trip, and each of
-- them goes back to the game (decision D103).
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

local Panels = StarterPlayer.StarterPlayerScripts.Client.UI.Panels

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local watch: Probe.Watch
-- The menu and the panels it opens, by the name of the panel.
local screens: { [string]: ClientContext.ScreenHandle }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	screens = {
		More = require(Panels.MorePanel).build(stage, ctx),
		Biomes = require(Panels.BiomesPanel).build(stage, ctx),
		Index = require(Panels.CollectionPanel).build(stage, ctx),
		Settings = require(Panels.SettingsPanel).build(stage, ctx),
	}
	ctx.PanelControls.open("More")
end)

afterEach(function()
	for _, screen in screens do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The window of `panel`, which is drawn while the panel is open.
local function windowOf(panel: string): GuiObject
	local window = screens[panel].instance:FindFirstChild("Window", true)
	assert(window and window:IsA("GuiObject"), `expected the window of {panel}`)
	return window
end

local function press(panel: string, name: string)
	Probe.handlers(watch, screens[panel].instance, name).activate(nil)
end

describe("MorePanel", function()
	for _, panel in { "Biomes", "Index", "Settings" } do
		it(`opens each panel from More: {panel}, which closes back to the game`, function()
			press("More", `Open{panel}`)
			local open = ctx.PanelControls.current()
			local isDrawn = windowOf(panel).Visible

			press(panel, "Close")

			expect(open).toBe(panel)
			expect(isDrawn).toBe(true)
			expect(Probe.shows(screens[panel].instance, panel)).toBe(true)
			expect(ctx.PanelControls.current()).toBeNil()
			-- The thumbstick left when More opened and is back now, once.
			expect(harness.touchControls).toEqual({ false, true })
		end)
	end

	it("closes with the X and goes back to the game", function()
		expect(windowOf("More").Visible).toBe(true)

		press("More", "Close")

		expect(ctx.PanelControls.current()).toBeNil()
		expect(harness.touchControls).toEqual({ false, true })
		expect(Stage.waitFor(function()
			return not windowOf("More").Visible
		end)).toBe(true)
	end)
end)

describe("MorePanel and the screen", function()
	it("closes when the screen grows and its buttons come out", function()
		screens.More.destroy()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		screens.More = require(Panels.MorePanel).build(layer, ctx)
		local onPhone = ctx.PanelControls.current()

		layer.Size = UDim2.fromOffset(1050, 727)

		expect(onPhone).toBe("More")
		expect(Stage.waitFor(function()
			return ctx.PanelControls.current() == nil
		end)).toBe(true)
	end)

	it("shows glass and not a hole in the windows that wait for their content", function()
		for _, panel in { "Index", "Settings" } do
			ctx.PanelControls.open(panel)
			local glass = windowOf(panel):FindFirstChild("Glass", true)
			assert(glass and glass:IsA("Frame"), `expected the glass of {panel}`)

			expect(glass.BackgroundTransparency).toBeLessThan(0.5)
			expect(glass:FindFirstChild("Studs")).toBeDefined()
			expect(glass.AbsoluteSize.Y).toBeGreaterThan(100)
		end
	end)
end)
