--!strict
-- Tests for CaptureButton: the HUD button that captures, shown only when there is something to
-- capture, with a bar that fills over the hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local HOLD = TripConfig.CaptureHoldSeconds

local harness: ClientHarness.Harness
local ctx: Context.ClientContext
local stage: ScreenGui
local screen: Context.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	local CaptureButton = require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.CaptureButton)
	screen = CaptureButton.build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function root(): GuiObject
	local instance = screen.instance
	assert(instance:IsA("GuiObject"), "expected the screen to be a GuiObject")
	return instance
end

local function fillOf(): number
	local bar = root():FindFirstChild("ProgressBar")
	local fill = bar and bar:FindFirstChild("Fill")
	assert(fill and fill:IsA("Frame"), "expected the fill of the bar")
	return fill.Size.X.Scale
end

local function beastInReach()
	ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
	ClientHarness.check(harness)
end

describe("CaptureButton visibility", function()
	it("shows only while a beast is in reach and an arm is free", function()
		expect(root().Visible).toBe(false)

		beastInReach()
		expect(root().Visible).toBe(true)

		ClientHarness.setCargo(harness, { "beast-1" })
		expect(root().Visible).toBe(false)
	end)
end)

describe("CaptureButton hold", function()
	it("fills its bar over the hold and empties it when the capture ends", function()
		beastInReach()

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD / 2)
		expect(fillOf()).toBeCloseTo(0.5)

		ctx.Carry.endCapture()
		expect(fillOf()).toBe(0)
	end)

	it("hands its button to the Capture action, so touch goes the way of E and ButtonX", function()
		local button = root():FindFirstChildWhichIsA("GuiButton", true)
		local action = harness.inputOwner:FindFirstChild("Capture", true)
		assert(button and action, "expected the button and the Capture action")

		local bound = false
		for _, child in action:GetChildren() do
			bound = bound or (child:IsA("InputBinding") and child.UIButton == button)
		end
		expect(bound).toBe(true)
	end)
end)
