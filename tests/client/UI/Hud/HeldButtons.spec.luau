--!strict
-- Tests for the buttons that are held down, Capture, Sprint and Calm: letting go of one is no click.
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
local LayersTypes = require(UI.Primitives.Layers)

type Build = (parent: Instance, ctx: ClientContext.ClientContext) -> ClientContext.ScreenHandle

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
-- Every button wired, with its handlers, in order.
local wired: { { any } }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	wired = jest.spyOn(require(UI.Primitives.Layers), "wire").mock.calls
end)

afterEach(function()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- How many clicks Audio hears of from each button of the screen, activated once by a finger.
local function clicksOf(build: Build): number
	local before = #wired
	local screen = build(stage, ctx)
	local clicks = 0
	local listening = require(UI.Motion).Tapped:Connect(function()
		clicks += 1
	end)
	expect(#wired).toBeGreaterThan(before)
	for index = before + 1, #wired do
		local handlers: LayersTypes.Handlers = wired[index][3]
		handlers.activate(Enum.UserInputType.Touch)
	end
	listening:Disconnect()
	screen.destroy()
	return clicks
end

describe("The buttons held down", function()
	it("make no click when they are let go of", function()
		-- With something to calm: a button that is off makes no sound anyway.
		ShopSteps.carry(harness, 1)
		ShopSteps.pushRaw(harness, { calmCharges = 2 })

		expect(clicksOf(require(UI.Hud.CaptureButton).build)).toBe(0)
		expect(clicksOf(require(UI.Hud.SprintButton).build)).toBe(0)
		expect(clicksOf(require(UI.Hud.CalmButton).build)).toBe(0)
		-- The three that always show, which are pressed and not held, do.
		expect(clicksOf(require(UI.Hud.PanelButtons).build)).toBe(3)
	end)
end)
