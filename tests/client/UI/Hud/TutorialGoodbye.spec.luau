--!strict
-- Tests for the goodbye of the tutorial (TutorialHint): it waits for the window that ended it to close, for a toast
-- goes over the title of a window (spec 012, BF).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local GOODBYE = "You're ready! Fill that pen!"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local toasts: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	toasts = {}
	jest.spyOn(require(UI.Primitives.Toast), "show").mockImplementation(function(text: string)
		table.insert(toasts, text)
	end)
	screen = require(UI.Hud.TutorialHint).build(stage, ctx)
	ShopSteps.pushRaw(harness, { tutorial = { step = 6, goal = "upgrade" } })
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("The goodbye of the tutorial", function()
	it("waits for the window that ended it to close, and is said once", function()
		ctx.PanelControls.open("Upgrades")
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		expect(toasts).toEqual({})

		ctx.PanelControls.close()
		expect(toasts).toEqual({ GOODBYE })
		ctx.PanelControls.open("Pen")
		ctx.PanelControls.close()
		expect(toasts).toEqual({ GOODBYE })
	end)

	it("waits for the next window too, when one opens another", function()
		ctx.PanelControls.open("Upgrades")
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		ctx.PanelControls.open("Shop")
		expect(toasts).toEqual({})

		ctx.PanelControls.close()
		expect(toasts).toEqual({ GOODBYE })
	end)
end)
