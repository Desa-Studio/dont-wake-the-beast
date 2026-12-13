--!strict
-- Tests for PanelButtons: the HUD buttons that open the pen and the upgrades panels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local LayersTypes = require(UI.Primitives.Layers)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
-- The handlers of each button of the screen, by name, caught on their way to Layers.wire.
local handlers: { [string]: LayersTypes.Handlers }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	local wire = jest.spyOn(require(UI.Primitives.Layers), "wire")
	screen = require(UI.Hud.PanelButtons).build(stage, ctx)
	handlers = {}
	for _, call in wire.mock.calls do
		handlers[call[1].Name] = call[3]
	end
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("PanelButtons", function()
	it("Pen opens the pen panel and Upgrades the upgrades panel", function()
		handlers.PenButton.activate(nil)
		expect(ctx.PanelControls.current()).toBe("Pen")

		handlers.UpgradesButton.activate(nil)
		expect(ctx.PanelControls.current()).toBe("Upgrades")
	end)
end)
