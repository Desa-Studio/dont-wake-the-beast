--!strict
-- Tests for CaptureButton: the HUD button that captures, shown only when there is something to
-- capture, with a bar that fills over the hold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local HOLD = TripConfig.CaptureHoldSeconds
local PLACE = require(StarterPlayer.StarterPlayerScripts.Client.UI.Theme).Sizes.CaptureButton

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local CaptureButton: typeof(require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.CaptureButton))

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	CaptureButton = require(StarterPlayer.StarterPlayerScripts.Client.UI.Hud.CaptureButton)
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

		-- Input binds a button once it is in the game: here, a resumption point after the build
		-- placed it on the stage.
		local bound = Stage.waitFor(function()
			for _, child in action:GetChildren() do
				if child:IsA("InputBinding") and child.UIButton == button then
					return true
				end
			end
			return false
		end)
		expect(bound).toBe(true)
	end)
end)

describe("CaptureButton under a finger", function()
	it("lets go of the Capture action when it hides, so a hidden button cannot hold it", function()
		beastInReach()
		local ended = 0
		ctx.Input.ActionEnded:Connect(function(action: ClientContext.GameAction)
			ended += if action == "Capture" then 1 else 0
		end)
		local action = harness.inputOwner:FindFirstChild("Capture", true)
		assert(action, "expected the Capture action")
		local finger = Instance.new("InputBinding")
		finger.Type = Enum.InputBindingType.Scriptable
		finger.Parent = action
		finger:Fire(true)
		task.wait()

		harness.ownPosition = harness.here + Vector3.new(40, 0, 0)
		ClientHarness.check(harness)

		expect(root().Visible).toBe(false)
		expect(Stage.waitFor(function()
			return ended > 0
		end)).toBe(true)
		finger:Destroy()
	end)
end)

describe("CaptureButton placement", function()
	it("keeps to the margin when the player does not play by touch", function()
		expect(CaptureButton.clearance(Enum.PreferredInput.KeyboardAndMouse, nil)).toBe(
			PLACE.Margin
		)
		expect(CaptureButton.clearance(Enum.PreferredInput.Gamepad, nil)).toBe(PLACE.Margin)
	end)

	it("sits above Roblox's jump button on touch, measured from it", function()
		-- The jump button's top is 160 real px above the bottom of a layer scaled to 0.8.
		local jump = { top = 178, layerBottom = 338, scale = 0.8 }

		local clearance = CaptureButton.clearance(Enum.PreferredInput.Touch, jump)

		expect(clearance).toBe(160 / 0.8 + PLACE.Gap)
	end)

	it("falls back to the Theme clearance on touch when there is no jump button", function()
		expect(CaptureButton.clearance(Enum.PreferredInput.Touch, nil)).toBe(PLACE.TouchClearance)
	end)
end)
