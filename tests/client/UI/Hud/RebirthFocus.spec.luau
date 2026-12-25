--!strict
-- Tests for RebirthScene with a gamepad (R012-AV): the window of the rebirth gives the focus back to the
-- button of the menu it came from, and the scene goes ahead all the same.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local button: TextButton

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	ctx = ClientHarness.boot(harness)
	-- Reason: the context is read only for the game; a test gives it a camera.
	local open = ctx :: any
	open.deps.film = function(): boolean
		return true
	end
	local hud = Instance.new("Frame")
	hud.Parent = stage
	button = Instance.new("TextButton")
	button.Parent = hud
	screen = require(UI.Hud.RebirthScene).build(stage, hud, ctx)
	Steps.push(harness, { plot = 1, coins = 20400, rebirths = 0, speed = 2000 })
	ClientHarness.advance(harness, 0)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("RebirthScene and the focus of a gamepad", function()
	it("plays when the window has given the focus back to its button", function()
		harness.selected = button

		Steps.push(harness, { coins = 0, rebirths = 1, speed = 0 })
		ClientHarness.advance(harness, 0)

		expect((screen.instance :: Frame).Visible).toBe(true)
		expect(harness.selected).toBeNil()
	end)

	it("leaves the focus where it is while a window is open", function()
		ctx.PanelControls.open("Rebirth")
		harness.selected = button

		Steps.push(harness, { coins = 0, rebirths = 1, speed = 0 })
		ClientHarness.advance(harness, 0)

		expect((screen.instance :: Frame).Visible).toBe(false)
		expect(harness.selected).toBe(button)
	end)
end)
